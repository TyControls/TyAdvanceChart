{ What the FMX host owes the chart and no picture shows: who takes focus on a
  press, the right button over a popup menu, a mouse taken away mid-drag, a
  repaint asked for inside a paint, Opacity, and a display scale that is no
  whole number. The window is kept transparent, off screen and inactive.

  THE MOUSE GOES IN THROUGH THE FORM, where the platform layer hands it over
  (TCommonCustomForm.MouseDown and its like, IControl.SetFocus and
  ShowContextMenu), in the orders FMX's platform layers call them. Not as
  window messages: Delphi 10.4's layer reads the real cursor's position, not
  the message's. And the context menu is asked for at two different moments,
  both replayed whatever compiler builds this: at the right button's RELEASE
  (Windows from Delphi 12 on: the menu in place of the MouseUp) and at its
  PRESS (macOS, and Windows under Delphi 10.4 and 11: the menu in place of
  the MouseDown, the MouseUp sent all the same). }
program tyadvchart_input_fmx;
{$APPTYPE CONSOLE}
uses
  System.SysUtils, System.Classes, System.Types, System.UITypes, System.Messaging,
  Winapi.Windows,
  FMX.Types, FMX.Forms, FMX.Controls, FMX.Graphics, FMX.Menus, FMX.Platform.Win,
  FMX.tyControls.Canvas, FMX.tyControls.AdvanceChart, tyControls.Bitmap, tyControls.Painter;

const
  Bars = '{"animation":false,"backgroundColor":"#000000",'
    + '"xAxis":{"type":"category","data":["A","B","C"]},"yAxis":{},'
    + '"series":[{"type":"bar","itemStyle":{"color":"#e03131"},"data":[2,8,5]}]}';
  { the chart's place in the form, and a point on it, in form units }
  ChartTop = 40;
  OverX = 240;
  OverY = ChartTop + 150;

type
  TProbeChart = class(TTyAdvanceChart)
  protected
    procedure Paint; override;
    procedure CaptureChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure DoContextPopup(MousePos: TPoint; var Handled: Boolean); override;
  public
    Log: string;
    Paints, HostUps: Integer;
    TakeMenu: Boolean;
    OptionInPaint: string;
    procedure HostUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
  end;

  TProbeMenu = class(TPopupMenu)
  public
    Chart: TProbeChart;
    procedure Popup(X, Y: Single); override;
  end;

  { something else that holds the keyboard, as an editor would }
  TFocusBox = class(TControl)
  public
    constructor Create(AOwner: TComponent); override;
  end;

procedure Check(Ok: Boolean; const Msg: string);
begin
  if not Ok then raise Exception.Create(Msg);
end;

procedure TProbeChart.Paint;
var
  S: string;
begin
  Inc(Paints);
  inherited;
  if OptionInPaint <> '' then
  begin
    { what a `finished` handler does: the option changes inside the paint }
    S := OptionInPaint;
    OptionInPaint := '';
    SetOption(S, True);
  end;
end;

procedure TProbeChart.HostUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
  X, Y: Single);
begin
  Inc(HostUps);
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
  Log := Log + Format('menu@%d,%d ', [MousePos.X, MousePos.Y]);
  inherited;
  if TakeMenu then Handled := True;
end;

procedure TProbeMenu.Popup(X, Y: Single);
begin
  { the real one would block in the platform's menu loop }
  Chart.Log := Chart.Log + 'popup ';
end;

constructor TFocusBox.Create(AOwner: TComponent);
begin
  inherited;
  CanFocus := True;
end;

type
  { when the platform asks for the context menu }
  TMenuAt = (maRelease, maPress);

const
  MenuAtName: array[TMenuAt] of string = ('menu at the release', 'menu at the press');

procedure LeftClick(Form: TForm);
begin
  Form.MouseDown(TMouseButton.mbLeft, [ssLeft], OverX, OverY);
  Form.MouseUp(TMouseButton.mbLeft, [], OverX, OverY);
end;

procedure RightClick(Form: TForm; C: TProbeChart; Order: TMenuAt);
var
  Where: TPointF;
  Over: IControl;
begin
  Where := Form.ClientToScreen(TPointF.Create(OverX, OverY));
  Over := C;
  if Order = maPress then
  begin
    Over.SetFocus;
    if not Over.ShowContextMenu(Where) then
      Form.MouseDown(TMouseButton.mbRight, [ssRight], OverX, OverY);
    Form.MouseUp(TMouseButton.mbRight, [], OverX, OverY);
  end
  else
  begin
    Form.MouseDown(TMouseButton.mbRight, [ssRight], OverX, OverY);
    Over.SetFocus;
    if not Over.ShowContextMenu(Where) then
      Form.MouseUp(TMouseButton.mbRight, [], OverX, OverY);
  end;
end;

procedure CheckFocus(Form: TForm; Box: TFocusBox; C: TProbeChart);
var
  Order: TMenuAt;
begin
  { NO TAB STOP, NO FOCUS, whatever the button and whenever the platform
    focuses: a chart dropped on a form must not pull the keyboard off its
    editors. }
  C.TabStop := False;
  Box.SetFocus;
  Check(Box.IsFocused, 'The box could not take focus');
  LeftClick(Form);
  Check(Box.IsFocused and not C.IsFocused, 'A chart that is no tab stop took focus on a click');
  for Order := Low(TMenuAt) to High(TMenuAt) do
  begin
    RightClick(Form, C, Order);
    Check(Box.IsFocused and not C.IsFocused,
      'A chart that is no tab stop took focus on a right click, ' + MenuAtName[Order]);
  end;
  { A TAB STOP takes it on the left button, as under the LCL and the VCL. The
    right button gives it none where the chart hears the press first. Where
    the platform focuses before any press is heard, FMX's own rule stands:
    the right button focuses whatever can be focused. }
  C.TabStop := True;
  RightClick(Form, C, maRelease);
  Check(Box.IsFocused and not C.IsFocused, 'The right button gave a tab-stop chart focus');
  RightClick(Form, C, maPress);
  Check(C.IsFocused, 'The platform could not focus a tab-stop chart');
  Box.SetFocus;
  LeftClick(Form);
  Check(C.IsFocused, 'A click did not focus a tab-stop chart');
  Box.SetFocus;
  C.TabStop := False;
  WriteLn('focus ok');
end;

procedure CheckContextMenu(Form: TForm; C: TProbeChart);
var
  Menu: TProbeMenu;
  At, Press: string;
  Where: TPointF;
  Order: TMenuAt;
begin
  At := Format('menu@%d,%d ', [OverX, OverY - ChartTop]);
  Menu := TProbeMenu.Create(Form);
  Menu.Chart := C;
  Menu.Parent := Form;
  C.OnMouseUp := C.HostUp;
  for Order := Low(TMenuAt) to High(TMenuAt) do
  begin
    { NO MENU: the press, the release, then the context event }
    C.PopupMenu := nil;
    C.Log := '';
    C.HostUps := 0;
    RightClick(Form, C, Order);
    Check(C.Log = 'down up ' + At, MenuAtName[Order] + ', no menu: ' + C.Log);
    Check(C.HostUps = 1, MenuAtName[Order] + ', no menu: the host''s releases');
    Check(Form.Captured = nil, 'The chart kept the mouse after a right click');
    { WITH A MENU the platform shows it in place of one of the two. Asked at
      the release, the chart still hears that release, and its contextmenu,
      before the menu opens. Asked at the press, the chart has had no press:
      the context event and the menu, and the release that follows is none
      of its business. }
    if Order = maRelease then Press := 'down up ' else Press := '';
    C.PopupMenu := Menu;
    C.Log := '';
    C.HostUps := 0;
    RightClick(Form, C, Order);
    Check(C.Log = Press + At + 'popup ', MenuAtName[Order] + ', a menu: ' + C.Log);
    Check(C.HostUps = Ord(Order = maRelease), MenuAtName[Order] + ', a menu: the host''s releases');
    Check(Form.Captured = nil, 'The chart kept the mouse behind its menu');
    { and a handler that takes the event keeps the menu shut }
    C.TakeMenu := True;
    C.Log := '';
    RightClick(Form, C, Order);
    Check(C.Log = Press + At, MenuAtName[Order] + ', a handled menu: ' + C.Log);
    Check(Form.Captured = nil, 'The chart kept the mouse after a handled menu');
    C.TakeMenu := False;
    { the next press is heard whole }
    C.PopupMenu := nil;
    C.Log := '';
    LeftClick(Form);
    Check(C.Log = 'down up ', MenuAtName[Order] + ', the click after a menu: ' + C.Log);
  end;
  { TWO MORE ORDERS OF macOS. An inactive window: the press, the menu, then
    the release all the same -- which the chart has had already, and the
    host's OnMouseUp too. }
  Where := Form.ClientToScreen(TPointF.Create(OverX, OverY));
  C.PopupMenu := Menu;
  C.HostUps := 0;
  C.Log := '';
  Form.MouseDown(TMouseButton.mbRight, [ssRight], OverX, OverY);
  (C as IControl).ShowContextMenu(Where);
  Form.MouseUp(TMouseButton.mbRight, [ssRight], OverX, OverY);
  Check(C.Log = 'down up ' + At + 'popup ', 'The menu between press and release: ' + C.Log);
  Check(C.HostUps = 1, 'The host heard one release twice');
  Check(Form.Captured = nil, 'The chart kept the mouse after the menu');
  { Control and the left button: the menu in place of the press, and the
    release of a press the chart never had is none of its business. }
  C.HostUps := 0;
  C.Log := '';
  (C as IControl).ShowContextMenu(Where);
  Form.MouseUp(TMouseButton.mbLeft, [ssCtrl], OverX, OverY);
  Check(C.Log = At + 'popup ', 'The menu in place of the press: ' + C.Log);
  Check(C.HostUps = 0, 'The host heard the release of no press');
  C.OnMouseUp := nil;
  C.PopupMenu := nil;
  WriteLn('context menu ok');
end;

procedure CheckCapture(Form: TForm; C: TProbeChart);
begin
  { ANOTHER WINDOW TAKES THE MOUSE mid-drag: the form is deactivated and no
    MouseUp comes. The chart is told, as WM_CAPTURECHANGED tells the VCL's. }
  C.Log := '';
  Form.MouseDown(TMouseButton.mbLeft, [ssLeft], OverX, OverY);
  Check((Form.Captured <> nil) and (Form.Captured.GetObject = C), 'A press did not capture the mouse');
  TMessageManager.DefaultManager.SendMessage(Form, TFormDeactivateMessage.Create(Form));
  Check(C.Log = 'down lost ', 'Deactivated mid-drag: ' + C.Log);
  Check(Form.Captured = nil, 'The chart kept the mouse of a deactivated form');
  { THE BUTTON CAME UP ELSEWHERE: the next move says no button is down. }
  C.Log := '';
  Form.MouseDown(TMouseButton.mbLeft, [ssLeft], OverX, OverY);
  Form.MouseMove([ssLeft], OverX + 5, OverY);
  Check(C.Log = 'down ', 'A drag is no lost capture: ' + C.Log);
  Form.MouseMove([], OverX + 10, OverY);
  Check(C.Log = 'down lost ', 'A move with no button down: ' + C.Log);
  Check(Form.Captured = nil, 'The chart kept the mouse with no button down');
  { an ordinary release is no lost capture }
  C.Log := '';
  LeftClick(Form);
  Check(C.Log = 'down up ', 'An ordinary click: ' + C.Log);
  WriteLn('capture ok');
end;

procedure Pump(Ms: Cardinal);
var
  Stop: UInt64;
begin
  Stop := GetTickCount64 + Ms;
  repeat
    Application.ProcessMessages;
    CheckSynchronize(5);
  until GetTickCount64 >= Stop;
end;

procedure CheckRepaintInsidePaint(Form: TForm; C: TProbeChart);
var
  Before: Integer;
begin
  { A HANDLER CHANGES THE OPTION INSIDE A PAINT. FMX drops a repaint asked
    for while its form is drawing; the frame with the new option must still
    come without anybody moving the mouse. }
  Pump(100);
  Before := C.Paints;
  C.OptionInPaint := StringReplace(Bars, '#e03131', '#2f9e44', []);
  C.Repaint;
  Pump(400);
  Check(C.OptionInPaint = '', 'The window did not paint');
  WriteLn('paints after an option set inside a paint: ', C.Paints - Before);
  Check(C.Paints >= Before + 2, 'A repaint asked for inside a paint never came');
  C.Option := Bars;
  WriteLn('repaint inside paint ok');
end;

function Painted(C: TTyAdvanceChart; Scale: Single; out W, H, CacheScale: Integer): TTyBitmap;
var
  Native: TBitmap;
begin
  W := Round(480 * Scale);
  H := Round(300 * Scale);
  Result := TTyBitmap.Create;
  Native := TBitmap.Create;
  try
    Native.SetSize(W, H);
    Native.BitmapScale := Scale;
    { the whole scale the chart draws its cache at for this canvas }
    CacheScale := TyCanvasDeviceScale(Native.Canvas).Scale;
    Check(Native.Canvas.BeginScene, 'BeginScene');
    try
      Native.Canvas.Clear(TAlphaColors.White);
      C.PaintTo(Native.Canvas, TRectF.Create(0, 0, 480, 300));
    finally
      Native.Canvas.EndScene;
    end;
    TyFromBitmap(Native, Result);
  finally
    Native.Free;
  end;
end;

procedure CheckOpacity(C: TTyAdvanceChart);
var
  B: TTyBitmap;
  P: TTyPixel;
  W, H, Cache: Integer;
begin
  { a black chart at half opacity over white is grey }
  C.Opacity := 0.5;
  B := Painted(C, 1, W, H, Cache);
  try
    P := B.GetPixel(4, 4);
    WriteLn('half opacity over white: ', P.red, ' ', P.green, ' ', P.blue);
    Check((P.red > 110) and (P.red < 145) and (P.green = P.red) and (P.blue = P.red),
      'Opacity did not reach the chart');
  finally
    B.Free;
    C.Opacity := 1;
  end;
  WriteLn('opacity ok');
end;

procedure CheckFractionalScale(C: TTyAdvanceChart);
const
  Scales: array[0..6] of Single = (1, 1.25, 1.5, 1.75, 2, 2.25, 2.5);
var
  B: TTyBitmap;
  P: TTyPixel;
  S: Single;
  W, H, X, Y, Cache, Bar, Edges: Integer;
  InBar: Boolean;
begin
  { THE CACHE NEVER HAS FEWER PIXELS THAN THE SCREEN. The painter draws at
    whole scales; rounding 125% down to 1 drew every chart at four fifths of
    the screen's resolution and let FMX stretch it. And never a whole scale
    more than it needs. }
  for S in Scales do
  begin
    B := Painted(C, S, W, H, Cache);
    try
      { one row all three bars reach, between two split lines }
      Y := Round(210 * S);
      Bar := 0;
      Edges := 0;
      InBar := False;
      for X := 0 to W - 1 do
      begin
        P := B.GetPixel(X, Y);
        if (P.red >= $d8) and (P.green < $40) then
        begin
          Inc(Bar);
          if not InBar then Inc(Edges);
          InBar := True;
        end
        else if (P.red < $10) and (P.green < $10) then InBar := False;
      end;
      WriteLn(Format('scale %.2f: cache at %dx, %d bar pixels of %d in the row',
        [S, Cache, Bar, W]));
      Check(Cache >= S, Format('The cache has fewer pixels than the screen at %.2f', [S]));
      Check(Cache < S + 1, Format('The cache is a whole scale too large at %.2f', [S]));
      Check((Edges = 3) and (Bar > W * 4 div 10) and (Bar < W * 6 div 10),
        Format('The picture is not whole at %.2f', [S]));
    finally
      B.Free;
    end;
  end;
  WriteLn('fractional scale ok');
end;

function Wanted(const Name: string): Boolean;
begin
  Result := (ParamCount = 0) or (ParamStr(1) = Name);
end;

procedure Run;
var
  Form: TForm;
  C: TProbeChart;
  Box: TFocusBox;
  Wnd: HWND;
begin
  Form := TForm.CreateNew(nil);
  try
    Form.BorderStyle := TFmxFormBorderStyle.None;
    Form.Position := TFormPosition.Designed;
    Form.SetBounds(-24000, -24000, 480, 360);
    Box := TFocusBox.Create(Form);
    Box.Parent := Form;
    Box.SetBounds(0, 0, 120, 30);
    C := TProbeChart.Create(Form);
    C.Parent := Form;
    C.SetBounds(0, ChartTop, 480, 300);
    C.Option := Bars;
    Check(C.OptionError = '', C.OptionError);
    Wnd := FormToHWND(Form);
    SetWindowLong(Wnd, GWL_EXSTYLE, GetWindowLong(Wnd, GWL_EXSTYLE)
      or WS_EX_LAYERED or WS_EX_NOACTIVATE or WS_EX_TOOLWINDOW);
    SetLayeredWindowAttributes(Wnd, 0, 0, LWA_ALPHA);
    ShowWindow(Wnd, SW_SHOWNOACTIVATE);
    { one check by name, or all of them }
    if Wanted('focus') then CheckFocus(Form, Box, C);
    if Wanted('menu') then CheckContextMenu(Form, C);
    if Wanted('capture') then CheckCapture(Form, C);
    if Wanted('repaint') then CheckRepaintInsidePaint(Form, C);
    if Wanted('opacity') then CheckOpacity(C);
    if Wanted('scale') then CheckFractionalScale(C);
  finally
    Form.Free;
  end;
end;

begin
  try
    Application.Initialize;
    Run;
    WriteLn('FMX INPUT OK');
  except
    on E: Exception do
    begin
      WriteLn(E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
