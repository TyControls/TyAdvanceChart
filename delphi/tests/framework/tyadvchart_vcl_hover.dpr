program tyadvchart_vcl_hover;
{$APPTYPE CONSOLE}
uses
  System.SysUtils, System.Classes, Winapi.Windows, Winapi.Messages, Vcl.Forms,
  Vcl.tyControls.AdvanceChart;

type
  THoverChart = class(TTyAdvanceChart)
  protected
    procedure Paint; override;
    procedure WndProc(var Msg: TMessage); override;
  public
    DirectPaints, DirectErases, TooltipFrames: Integer;
  end;

procedure THoverChart.Paint;
begin
  { A window DC would expose the static layer before the tooltip is drawn.
    PaintTo always receives a supplied DC and cannot detect this regression. }
  if WindowFromDC(Canvas.Handle) = Handle then Inc(DirectPaints);
  inherited;
  if TooltipShown then Inc(TooltipFrames);
end;

procedure THoverChart.WndProc(var Msg: TMessage);
begin
  if (Msg.Msg = WM_ERASEBKGND) and (WindowFromDC(Msg.WParam) = Handle) then
    Inc(DirectErases);
  inherited;
end;

procedure CheckHover(Dirty: Boolean);
var
  Form: TForm;
  Chart: THoverChart;
  I: Integer;
begin
  Form := TForm.CreateNew(nil);
  try
    { A hidden HWND has no update region for BeginBufferedPaint. Keep this
      window transparent, off screen and inactive while exercising WM_PAINT. }
    Form.Position := poDesigned;
    Form.BorderStyle := bsNone;
    Form.SetBounds(-24000, -24000, 480, 300);
    Form.AlphaBlend := True;
    Form.AlphaBlendValue := 0;
    Chart := THoverChart.Create(Form);
    Chart.Parent := Form;
    Chart.SetBounds(0, 0, 480, 300);
    Chart.UseDirtyRect := Dirty;
    Chart.Option := '{"animation":false,"tooltip":{"trigger":"axis","transitionDuration":0},'
      + '"xAxis":{"type":"category","data":["A","B","C"]},"yAxis":{},'
      + '"series":[{"type":"bar","data":[4,7,5]}]}';
    if Chart.OptionError <> '' then raise Exception.Create(Chart.OptionError);
    ShowWindow(Form.Handle, SW_SHOWNOACTIVATE);
    ShowWindow(Chart.Handle, SW_SHOWNOACTIVATE);
    Chart.Update;
    Chart.DirectPaints := 0;
    Chart.DirectErases := 0;
    Chart.TooltipFrames := 0;
    for I := 0 to 23 do
    begin
      SendMessage(Chart.Handle, WM_MOUSEMOVE, 0, MakeLParam(80 + I * 13, 148));
      CheckSynchronize;  { run the queued dirty-rectangle flush }
      Chart.Update;
    end;
    WriteLn('dirty=', Dirty, ' tooltip frames=', Chart.TooltipFrames,
      ' direct paints=', Chart.DirectPaints, ' direct erases=', Chart.DirectErases);
    if Chart.TooltipFrames < 2 then raise Exception.Create('Mouse moves did not repaint the tooltip');
    if (Chart.DirectPaints <> 0) or (Chart.DirectErases <> 0) then
      raise Exception.Create('VCL exposed an intermediate frame during hover');
  finally
    Form.Free;
  end;
end;

begin
  try
    Application.Initialize;
    CheckHover(False);
    CheckHover(True);
    WriteLn('VCL HOVER OK');
  except
    on E: Exception do
    begin
      WriteLn(E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
