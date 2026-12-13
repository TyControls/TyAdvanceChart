{ What the VCL host owes the chart and no picture shows: who takes focus on a
  press, and that an ordinary release is still a click. It sends the chart
  the messages Windows would, in a window kept transparent, off screen and
  out of the foreground. }
program tyadvchart_input_vcl;
{$APPTYPE CONSOLE}
uses
  System.SysUtils, System.Classes, System.Types, System.UITypes,
  Winapi.Windows, Winapi.Messages,
  Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.Graphics,
  Vcl.tyControls.AdvanceChart, tyControls.AdvanceChart.Paint;

var
  { a node of the tree, in the chart's client pixels }
  OverX, OverY: Integer;

type
  TQuietForm = class(TForm)
  protected
    procedure CreateParams(var Params: TCreateParams); override;
  end;

  TProbeChart = class(TTyAdvanceChart)
  protected
    procedure CaptureChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure DoContextPopup(MousePos: TPoint; var Handled: Boolean); override;
  public
    Log: string;
    Toggles: Integer;
    { the window a menu's loop would give the mouse to, inside the context event }
    Thief: HWND;
    procedure Toggled(Sender: TObject; ASeriesIndex, ADataIndex: Integer);
  end;

procedure Check(Ok: Boolean; const Msg: string);
begin
  if not Ok then raise Exception.Create(Msg);
end;

procedure TQuietForm.CreateParams(var Params: TCreateParams);
begin
  inherited;
  Params.ExStyle := Params.ExStyle or WS_EX_NOACTIVATE or WS_EX_TOOLWINDOW;
end;

procedure TProbeChart.Toggled(Sender: TObject; ASeriesIndex, ADataIndex: Integer);
begin
  Inc(Toggles);
end;

procedure TProbeChart.CaptureChanged;
begin
  Log := Log + 'lost ';
  inherited;
end;

procedure TProbeChart.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  Log := Log + 'down ';
  inherited;
end;

procedure TProbeChart.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  Log := Log + 'up ';
  inherited;
end;

procedure TProbeChart.DoContextPopup(MousePos: TPoint; var Handled: Boolean);
begin
  Log := Log + 'menu ';
  inherited;
  { keep a real menu from opening }
  Handled := True;
  if Thief <> 0 then SetCapture(Thief);
end;

procedure Click(C: TTyAdvanceChart; Right: Boolean);
var
  At: LPARAM;
begin
  At := MakeLParam(OverX, OverY);
  if Right then
  begin
    SendMessage(C.Handle, WM_RBUTTONDOWN, MK_RBUTTON, At);
    SendMessage(C.Handle, WM_RBUTTONUP, 0, At);
  end
  else
  begin
    SendMessage(C.Handle, WM_LBUTTONDOWN, MK_LBUTTON, At);
    SendMessage(C.Handle, WM_LBUTTONUP, 0, At);
  end;
end;

procedure CheckFocus(Form: TForm; Edit: TEdit; C: TProbeChart);
begin
  { NO TAB STOP, NO FOCUS: a chart dropped on a form must not pull the
    keyboard off its editors. }
  Check(not C.TabStop, 'A chart is no tab stop until its host says so');
  Edit.SetFocus;
  Check(Form.ActiveControl = Edit, 'The edit could not take focus');
  Click(C, False);
  Check(Form.ActiveControl = Edit, 'A chart that is no tab stop took focus on a click');
  { A TAB STOP takes it on the left button, as under the LCL. }
  C.TabStop := True;
  Click(C, True);
  Check(Form.ActiveControl = Edit, 'The right button gave a tab-stop chart focus');
  Click(C, False);
  Check(Form.ActiveControl = C, 'A click did not focus a tab-stop chart');
  Edit.SetFocus;
  C.TabStop := False;
  WriteLn('focus ok');
end;

procedure CheckClick(C: TProbeChart; Thief: HWND);
var
  Up: LPARAM;
begin
  { AN ORDINARY RELEASE IS A CLICK. The VCL lets go of the mouse before it
    calls MouseUp, and WM_CAPTURECHANGED arrives in between: taken for a
    mouse lost mid-drag it ended the press, and nothing that waits for a
    click -- a tree node's toggle, a tooltip triggered on one -- heard it. }
  Up := MakeLParam(OverX, OverY);
  C.Log := '';
  C.Toggles := 0;
  Click(C, False);
  Check(C.Log = 'down up ', 'An ordinary click: ' + C.Log);
  Check(C.Toggles = 1, 'A click did not toggle the tree node');
  { the right button: Windows asks for the menu inside the release, and
    the VCL calls MouseUp once that is answered }
  C.Log := '';
  Click(C, True);
  Check(C.Log = 'down menu up ', 'A right click: ' + C.Log);
  { ANOTHER WINDOW TAKES THE MOUSE mid-press: that one is a lost capture,
    and the release that follows is no click }
  C.Log := '';
  C.Toggles := 0;
  SendMessage(C.Handle, WM_LBUTTONDOWN, MK_LBUTTON, Up);
  Check(GetCapture = C.Handle, 'A press did not capture the mouse');
  ReleaseCapture;
  Check(C.Log = 'down lost ', 'The mouse taken away mid-press: ' + C.Log);
  SendMessage(C.Handle, WM_LBUTTONUP, 0, Up);
  Check(C.Toggles = 0, 'A mouse lost mid-press still made a click');
  { A MENU TAKES THE MOUSE WHILE THE LEFT BUTTON STILL DRAGS. Windows asks for
    the menu INSIDE the right button's release, and the menu's loop captures:
    that is a mouse lost too, not a release letting go of its own capture --
    the VCL captures on the left button only. }
  C.Log := '';
  C.Toggles := 0;
  SendMessage(C.Handle, WM_LBUTTONDOWN, MK_LBUTTON, Up);
  C.Thief := Thief;
  SendMessage(C.Handle, WM_RBUTTONDOWN, MK_LBUTTON or MK_RBUTTON, Up);
  SendMessage(C.Handle, WM_RBUTTONUP, MK_LBUTTON, Up);
  C.Thief := 0;
  Check(C.Log = 'down down menu lost up ', 'A menu opened mid-drag: ' + C.Log);
  ReleaseCapture;
  SendMessage(C.Handle, WM_LBUTTONUP, 0, Up);
  Check(C.Toggles = 0, 'A drag a menu interrupted still made a click');
  WriteLn('click ok');
end;

procedure FindNode(C: TTyAdvanceChart);
var
  Bmp: TBitmap;
  X, Y: Integer;
begin
  { a paint lays the chart out; then the first point over the node `a` }
  Bmp := TBitmap.Create;
  try
    Bmp.SetSize(C.Width, C.Height);
    C.PaintTo(Bmp.Canvas.Handle, 0, 0);
  finally
    Bmp.Free;
  end;
  OverX := -1;
  for Y := 0 to C.Height div 5 - 1 do
    for X := 0 to C.Width div 5 - 1 do
      if (OverX < 0) and (C.HitTestAt(X * 5 + 2, Y * 5 + 2).DataIndex = 1) then
      begin
        OverX := X * 5 + 2;
        OverY := Y * 5 + 2;
      end;
  Check(OverX >= 0, 'The tree''s node was not found');
end;

procedure Run;
var
  Form: TForm;
  Edit: TEdit;
  C: TProbeChart;
begin
  Form := TQuietForm.CreateNew(nil);
  try
    Form.Position := poDesigned;
    Form.BorderStyle := bsNone;
    Form.SetBounds(-24000, -24000, 480, 340);
    Form.AlphaBlend := True;
    Form.AlphaBlendValue := 0;
    Edit := TEdit.Create(Form);
    Edit.Parent := Form;
    Edit.SetBounds(0, 0, 120, 24);
    C := TProbeChart.Create(Form);
    C.Parent := Form;
    C.SetBounds(0, 40, 480, 300);
    C.OnTreeExpandAndCollapse := C.Toggled;
    C.Option := '{"animation":false,"series":[{"type":"tree","symbolSize":30,'
      + '"data":[{"name":"root","children":[{"name":"a","children":[{"name":"a1"},'
      + '{"name":"a2"}]},{"name":"b"}]}]}]}';
    Check(C.OptionError = '', C.OptionError);
    Form.Visible := True;
    FindNode(C);
    if (ParamCount = 0) or (ParamStr(1) = 'focus') then CheckFocus(Form, Edit, C);
    if (ParamCount = 0) or (ParamStr(1) = 'click') then CheckClick(C, Edit.Handle);
  finally
    Form.Free;
  end;
end;

begin
  try
    Application.Initialize;
    Run;
    WriteLn('VCL INPUT OK');
  except
    on E: Exception do
    begin
      WriteLn(E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
