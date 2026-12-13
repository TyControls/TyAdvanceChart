{ An actual form and chart. No display or user interaction needed. }
procedure Check(Ok: Boolean; const Msg: string);
begin
  if not Ok then raise Exception.Create(Msg);
end;

type
  TChartAccess = class(TTyAdvanceChart);

procedure CheckPainting(C: TTyAdvanceChart; Dirty: Boolean; PPI: Integer);
var
  Native: TBitmap;
  CheckBmp: TTyBitmap;
  P: TTyPixel;
  X, Y, W, H, Count, LastX: Integer;
begin
  W := 480 * PPI div 96;
  H := 300 * PPI div 96;
  {$IFNDEF TY_FMX}
  C.ScaleForPPI(PPI);
  C.SetBounds(0, 0, W, H);
  {$ENDIF}
  C.UseDirtyRect := Dirty;
  Native := TBitmap.Create;
  try
    Native.SetSize(W, H);
    {$IFDEF TY_FMX}
    Native.BitmapScale := PPI / 96;
    Check(Native.Canvas.BeginScene, 'BeginScene');
    try
      C.PaintTo(Native.Canvas, TRectF.Create(0, 0, 480, 300));
    finally
      Native.Canvas.EndScene;
    end;
    {$ELSE}
    C.PaintTo(Native.Canvas.Handle, 0, 0);
    {$ENDIF}
    CheckBmp := TTyBitmap.Create;
    try
      TyFromBitmap(Native, CheckBmp);
      Count := 0;
      LastX := 0;
      for Y := 0 to H-1 do
        for X := 0 to W-1 do
        begin
          P := CheckBmp.GetPixel(X, Y);
          if (P.red = $e0) and (P.green = $31) and (P.blue = $31) then
          begin
            Inc(Count);
            if X > LastX then LastX := X;
          end;
        end;
      WriteLn('native bar pixels at ', PPI, ' PPI, dirty=', Dirty, ': ', Count);
      Check((Count > W * H div 10) and (Count < W * H div 4)
        and (LastX > W * 7 div 10) and (LastX < W * 95 div 100),
        'Scaled PaintTo missing or clipping bars');
    finally
      CheckBmp.Free;
    end;
  finally
    Native.Free;
  end;
end;

procedure CheckStreaming(C: TTyAdvanceChart);
var
  Stream: TMemoryStream;
  Saved: TTyAdvanceChart;
begin
  Stream := TMemoryStream.Create;
  try
    Stream.WriteComponent(C);
    Stream.Position := 0;
    Saved := TTyAdvanceChart.Create(nil);
    try
      Stream.ReadComponent(Saved);
      Check(C.Option = Saved.Option, 'Option did not survive component streaming');
      Check(C.UseDirtyRect = Saved.UseDirtyRect, 'UseDirtyRect did not persist');
    finally
      Saved.Free;
    end;
  finally
    Stream.Free;
  end;
end;

procedure CheckKeys(C: TTyAdvanceChart);
var
  Key: Word;
  {$IFDEF TY_FMX}Ch: WideChar;{$ENDIF}
begin
  Check(C.SetKeyboardItem(0, 0), 'Cannot place keyboard focus');
  Key := vkRight;
  {$IFDEF TY_FMX}
  Ch := #0;
  TChartAccess(C).KeyDown(Key, Ch, []);
  {$ELSE}
  TChartAccess(C).KeyDown(Key, []);
  {$ENDIF}
  Check((Key = 0) and (C.KeyboardItem.RawDataIndex = 1), 'Right arrow did not move focus');
  C.ClearKeyboardItem;
end;

procedure CheckWheel(C: TTyAdvanceChart);
var
  Handled: Boolean;
begin
  { Position the chart well away from the screen origin. }
  C.SetBounds(650, 30, 480, 300);
  C.SetOption('{"animation":false,"xAxis":{},"yAxis":{},'
    + '"dataZoom":[{"type":"inside","throttle":0}],'
    + '"series":[{"type":"line","data":[[0,1],[10,2],[50,3]]}]}', True);
  C.RenderToBitmap.Free;
  {$IFDEF TY_FMX}
  TChartAccess(C).MouseMove([], Single(240), Single(150));
  Handled := False;
  TChartAccess(C).MouseWheel([], 120, Handled);
  {$ELSE}
  Handled := TChartAccess(C).DoMouseWheel([], 120, C.ClientToScreen(Point(240, 150)));
  {$ENDIF}
  Check(Handled, 'Wheel over the plot did not reach inside zoom');
end;

procedure Run;
const
  Bars = '{"animation":false,"backgroundColor":"#ffffff",'
    + '"xAxis":{"type":"category","data":["A","B","C"]},"yAxis":{},'
    + '"series":[{"type":"bar","itemStyle":{"color":"#e03131"},"data":[2,8,5]}]}';
var
  Form: TForm;
  C: TTyAdvanceChart;
  B: TTyBitmap;
  X, Y, RedCount: Integer;
  P: TTyPixel;
  Bytes: TBytes;
  Url: string;
  Controller: TTyStyleController;
begin
  Form := TForm.CreateNew(nil);
  try
    C := TTyAdvanceChart.Create(Form);
    C.Parent := Form;
    C.SetBounds(0, 0, 480, 300);
    Controller := TTyStyleController.Create(Form);
    C.Controller := Controller;
    C.Option := Bars;
    Check(C.OptionError = '', C.OptionError);
    Check(Pos('"bar"', C.GetOptionJson) > 0, 'Option did not reach the chart');
    B := C.RenderToBitmap;
    try
      Check((B.Width = 480) and (B.Height = 300), 'Wrong export size');
      RedCount := 0;
      for Y := 0 to B.Height-1 do
        for X := 0 to B.Width-1 do
        begin
          P := B.GetPixel(X,Y);
          if (P.red = $e0) and (P.green = $31) and (P.blue = $31) and (P.alpha = 255) then
            Inc(RedCount);
        end;
      Check(RedCount > 5000, 'Missing red bars');
      WriteLn('bar pixels ', RedCount);
    finally
      B.Free;
    end;
    CheckPainting(C, False, 96);
    CheckPainting(C, False, 144);
    CheckPainting(C, False, 192);
    CheckPainting(C, True, 192);
    { A fresh scene can request a completely unchanged cached frame. }
    CheckPainting(C, True, 192);
    CheckPainting(C, True, 144);
    CheckPainting(C, True, 96);
    CheckKeys(C);
    TyRegisterBuiltinThemes;
    Controller.ThemeName := 'default';
    Controller.Mode := 'dark';
    Check(C.ActiveController.Mode = 'dark', 'Theme not switched');
    Controller.Free;
    Check(C.Controller = nil, 'Dangling controller');
    CheckStreaming(C);
    Url := C.GetDataURL('{"type":"webp"}');
    Check(Pos('data:image/png;base64,iVBOR', Url) = 1, 'Fallback MIME or base64');
    Check((Pos(#10, Url) = 0) and (Pos(#13, Url) = 0), 'Wrapped Base64 in chart URL');
    Url := C.GetConnectedDataURL('{}');
    Check((Pos('data:image/png;base64,iVBOR', Url) = 1) and (Pos(#10, Url) = 0)
      and (Pos(#13, Url) = 0), 'Invalid connected chart URL');
    C.Width := 400;
    B := C.RenderToBitmap('{"pixelRatio":2}');
    try
      Check((B.Width = 800) and (B.Height = 600), 'Resize or pixel ratio failed');
    finally
      B.Free;
    end;
    Bytes := C.SaveToBytes;
    Check((Length(Bytes)>8) and (Bytes[0]=$89) and (Bytes[1]=$50), 'PNG export');
    Bytes := C.SaveToBytes('{"type":"jpeg"}');
    Check((Length(Bytes)>2) and (Bytes[0]=$ff) and (Bytes[1]=$d8), 'JPEG export');
    Bytes := C.SaveToBytes('{"type":"webp"}');
    Check((Length(Bytes)>8) and (Bytes[0]=$89) and (Bytes[1]=$50), 'WebP fallback');
    CheckWheel(C);
  finally
    Form.Free;
  end;
end;

begin
  try
    Application.Initialize;
    Run;
    WriteLn('CHART OK');
  except
    on E: Exception do
    begin
      WriteLn(E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
