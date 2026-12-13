{$I tyControls.Compiler.inc}
interface

uses
  System.SysUtils, System.Classes, System.Types, System.UITypes,
  {$IFDEF TY_VCL}
  Winapi.Messages, Vcl.Controls, Vcl.Graphics, Vcl.tyControls.Controller,
  {$ELSE}
  System.Messaging, FMX.Controls, FMX.Types, FMX.Graphics, FMX.tyControls.Controller,
  {$ENDIF}
  tyControls.Types, tyControls.StyleModel, tyControls.Painter,
  tyControls.Accessible, tyControls.ControllerSupport;

{$IFDEF TY_FMX}
const mbLeft = TMouseButton.mbLeft;
{$ENDIF}

type
  TTyCustomControl = class({$IFDEF TY_VCL}TCustomControl{$ELSE}TControl, ITyRepaintHost{$ENDIF})
  private
    FController: TTyCustomStyleController;
    FStyleClass, FStyleOverride: string;
    FAccRoot: TLazAccessibleObject;
    {$IFDEF TY_VCL}
    { the next capture change is a release letting go: see WndProc }
    FOwnRelease: Boolean;
    {$ENDIF}
    {$IFDEF TY_FMX}
    FPointer: TPoint;
    { the presses this control has heard and not seen end }
    FDown: set of TMouseButton;
    { ShowContextMenu is ending the right press; it has ended it }
    FInMenu, FMenuUp: Boolean;
    FPainting: Boolean;
    FRepaintTimer: TTimer;
    procedure FormDeactivated(const Sender: TObject; const M: System.Messaging.TMessage);
    procedure EndPresses;
    procedure RepaintTimerFired(Sender: TObject);
    function ContextPopupAt(const P: TPoint): Boolean;
    {$ENDIF}
    function GetVersion: string;
    procedure SetController(Value: TTyCustomStyleController);
    procedure SetStyleClass(const Value: string);
    procedure SetStyleOverride(const Value: string);
    {$IFDEF TY_VCL}
    procedure WMCaptureChanged(var Message: TMessage); message WM_CAPTURECHANGED;
    procedure WMGetDlgCode(var Message: TMessage); message WM_GETDLGCODE;
    {$ELSE}
    function GetClientWidth: Integer;
    function GetClientHeight: Integer;
    {$ENDIF}
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    function GetStyleTypeKey: string; virtual; abstract;
    function ResolveFontSize(const AStyle: TTyStyleSet): Integer;
    procedure DrawFrame(APainter: TTyPainter; const ARect: TRect; const AStyle: TTyStyleSet);
    function GetAccessibleObject: TLazAccessibleObject;
    procedure PointerStateChanged; virtual;
    procedure CaptureChanged; virtual;
    procedure MouseLeave; virtual;
    {$IFDEF TY_VCL}
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    function GetClientRect: TRect; override;
    function GetClientOrigin: TPoint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure WndProc(var Message: TMessage); override;
    {$ELSE}
    procedure DoMouseLeave; override;
    function GetCanFocus: Boolean; override;
    function ShowContextMenu(const ScreenPosition: TPointF): Boolean; override;
    procedure Painting; override;
    procedure AfterPaint; override;
    {$ENDIF}
    {$IFDEF TY_FMX}
    function ClientRect: TRect;
    function Focused: Boolean;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X,Y: Single); overload; override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X,Y: Single); overload; override;
    procedure MouseMove(Shift: TShiftState; X,Y: Single); overload; override;
    procedure MouseWheel(Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean); override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); overload; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X,Y: Integer); reintroduce; overload; virtual;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X,Y: Integer); reintroduce; overload; virtual;
    procedure MouseMove(Shift: TShiftState; X,Y: Integer); reintroduce; overload; virtual;
    procedure KeyDown(var Key: Word; Shift: TShiftState); reintroduce; overload; virtual;
    procedure DoContextPopup(MousePos: TPoint; var Handled: Boolean); virtual;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; virtual;
    property ClientWidth: Integer read GetClientWidth;
    property ClientHeight: Integer read GetClientHeight;
    {$ENDIF}
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    {$IFDEF TY_FMX}
    procedure Invalidate; virtual;
    {$ENDIF}
    function ActiveController: TTyCustomStyleController;
    property Controller: TTyCustomStyleController read FController write SetController;
    property StyleClass: string read FStyleClass write SetStyleClass;
    property StyleOverride: string read FStyleOverride write SetStyleOverride;
  published
    property Version: string read GetVersion;
    property Enabled;
    property Visible;
    property Align;
    property Anchors;
    property TabOrder;
    property TabStop default False;
    property PopupMenu;
    property OnClick;
    property OnDblClick;
    property OnMouseDown;
    property OnMouseUp;
    property OnMouseMove;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseWheel;
    property OnResize;
    property OnKeyDown;
    property OnKeyUp;
    property OnEnter;
    property OnExit;
    {$IFDEF TY_VCL}
    property Color;
    property Font;
    property ParentFont;
    property ShowHint;
    property ParentShowHint;
    property Constraints;
    property OnKeyPress;
    property OnContextPopup;
    {$ELSE}
    property CanFocus default True;
    property HitTest;
    property Margins;
    property Padding;
    property Position;
    property Size;
    property Opacity;
    {$ENDIF}
  end;

function TyTabHeld: Boolean;
function TyShiftHeld: Boolean;
{$IFDEF TY_VCL}
procedure TyInvalidateRect(Wnd: NativeUInt; Area: PRect; Erase: Boolean);
{$ENDIF}

implementation

uses
  {$IFDEF MSWINDOWS}Winapi.Windows,{$ENDIF}
  {$IFDEF TY_VCL}Vcl.Forms{$ELSE}FMX.Forms, FMX.tyControls.Canvas{$ENDIF};

{$IFDEF TY_VCL}
procedure TyInvalidateRect(Wnd: NativeUInt; Area: PRect; Erase: Boolean);
begin
  Winapi.Windows.InvalidateRect(Wnd, Area, Erase);
end;
{$ENDIF}

function TyTabHeld: Boolean;
begin
  {$IFDEF MSWINDOWS}Result := GetKeyState(VK_TAB) < 0;{$ELSE}Result := False;{$ENDIF}
end;

function TyShiftHeld: Boolean;
begin
  {$IFDEF MSWINDOWS}Result := GetKeyState(VK_SHIFT) < 0;{$ELSE}Result := False;{$ENDIF}
end;

constructor TTyCustomControl.Create(AOwner: TComponent);
begin
  inherited;
  {$IFDEF TY_VCL}
  ControlStyle := ControlStyle + [csOpaque, csCaptureMouse, csDoubleClicks];
  {$ELSE}
  CanFocus := True;
  AutoCapture := True;
  TMessageManager.DefaultManager.SubscribeToMessage(TFormDeactivateMessage, FormDeactivated);
  {$ENDIF}
  ActiveController.RegisterStyleable(Self);
end;

destructor TTyCustomControl.Destroy;
begin
  {$IFDEF TY_FMX}
  TMessageManager.DefaultManager.Unsubscribe(TFormDeactivateMessage, FormDeactivated);
  FRepaintTimer.Free;
  {$ENDIF}
  ActiveController.UnregisterStyleable(Self);
  FAccRoot.Free;
  inherited;
end;

function TTyCustomControl.GetVersion: string;
begin
  Result := TyVersion;
end;

function TTyCustomControl.GetAccessibleObject: TLazAccessibleObject;
begin
  if FAccRoot = nil then FAccRoot := TLazAccessibleObject.Create;
  Result := FAccRoot;
end;

function TTyCustomControl.ActiveController: TTyCustomStyleController;
begin
  Result := FController;
  if Result = nil then Result := TyDefaultController;
end;

procedure TTyCustomControl.SetController(Value: TTyCustomStyleController);
begin
  if Value = FController then Exit;
  ActiveController.UnregisterStyleable(Self);
  if FController <> nil then FController.RemoveFreeNotification(Self);
  FController := Value;
  if FController <> nil then FController.FreeNotification(Self);
  ActiveController.RegisterStyleable(Self);
  Invalidate;
end;

procedure TTyCustomControl.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FController) then
  begin
    FController := nil;
    if not (csDestroying in ComponentState) then
    begin
      ActiveController.RegisterStyleable(Self);
      Invalidate;
    end;
  end;
end;

procedure TTyCustomControl.SetStyleClass(const Value: string);
begin
  if Value = FStyleClass then Exit;
  FStyleClass := Value;
  Invalidate;
end;

procedure TTyCustomControl.SetStyleOverride(const Value: string);
begin
  if Value = FStyleOverride then Exit;
  FStyleOverride := Value;
  Invalidate;
end;

function TTyCustomControl.ResolveFontSize(const AStyle: TTyStyleSet): Integer;
begin
  if AStyle.FontSize > 0 then Exit(AStyle.FontSize);
  {$IFDEF TY_VCL}
  if not ParentFont and (Font.Size > 0) then Exit(Font.Size);
  {$ENDIF}
  Result := ActiveController.Metric('--font-size-base', 0);
  if Result <= 0 then Result := 9;
end;

procedure TTyCustomControl.DrawFrame(APainter: TTyPainter; const ARect: TRect;
  const AStyle: TTyStyleSet);
var
  S: TTyStyleSet;
  Corners: TTyCorners;
begin
  S := AStyle;
  if FStyleOverride <> '' then TyMergeStyleSet(S, ActiveController.Model.ResolveOverride(FStyleOverride));
  Corners := TyEffectiveCorners(S);
  if (tpShadow in S.Present) and (TyAlphaOf(S.ShadowColor) > 0) then
    APainter.DropShadow(ARect, S.BorderRadius, S.ShadowColor, S.ShadowBlur, S.ShadowOffset);
  if tpBackground in S.Present then
    APainter.FillBackground(ARect, S.Background, Corners, TyBorderVisible(S));
  if TyBorderVisible(S) then
    APainter.StrokeBorder(ARect, Corners, S.BorderWidth, S.BorderColor);
end;

procedure TTyCustomControl.PointerStateChanged;
begin
  Invalidate;
end;

procedure TTyCustomControl.CaptureChanged;
begin
end;

{$IFDEF TY_VCL}
procedure TTyCustomControl.CMMouseLeave(var Message: TMessage);
{$ELSE}
procedure TTyCustomControl.DoMouseLeave;
{$ENDIF}
begin
  inherited;
  MouseLeave;
end;

procedure TTyCustomControl.MouseLeave;
begin
  PointerStateChanged;
end;

{$IFDEF TY_VCL}
{ Streaming an Option or exporting a detached chart must not create a
  window. The VCL's default ClientRect reads Handle even during loading. }
function TTyCustomControl.GetClientRect: TRect;
begin
  if HandleAllocated or ((Parent <> nil) and not (csLoading in ComponentState)) then
    Result := inherited GetClientRect
  else Result := Rect(0, 0, Width, Height);
end;

function TTyCustomControl.GetClientOrigin: TPoint;
begin
  if HandleAllocated or ((Parent <> nil) and not (csLoading in ComponentState)) then
    Result := inherited GetClientOrigin
  else Result := Point(Left, Top);
end;

procedure TTyCustomControl.WndProc(var Message: TMessage);
begin
  { A RELEASE THAT WILL LET GO OF THE MOUSE. The VCL captures on the left
    button and gives the capture up before it calls MouseUp, and Windows says
    so at once: the NEXT capture change is that letting go. One change and no
    more -- Windows asks for a context menu inside the right button's
    release, and a menu that takes the mouse from a left drag is a mouse
    lost. Nothing is touched after the message: a handler may have freed the
    control. }
  if Message.Msg = WM_LBUTTONUP then
    FOwnRelease := (csCaptureMouse in ControlStyle) and MouseCapture;
  inherited;
end;

procedure TTyCustomControl.WMCaptureChanged(var Message: TMessage);
begin
  inherited;
  { CaptureChanged is a mouse LOST: taken by another window, or let go where
    this control will hear of no release. The release's own letting go is
    none -- told as one, it ended the press before its click was judged. }
  if FOwnRelease then FOwnRelease := False
  else if not (csDestroying in ComponentState) then CaptureChanged;
end;

procedure TTyCustomControl.WMGetDlgCode(var Message: TMessage);
begin
  inherited;
  Message.Result := Message.Result or DLGC_WANTARROWS;
end;

procedure TTyCustomControl.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  Form: TCustomForm;
begin
  FOwnRelease := False;
  inherited;
  { THE VCL FOCUSES ONLY A NATIVE CONTROL ON A CLICK. This one takes focus on
    the left button where the host made it a tab stop, the rule of the LCL
    base: a control that is none never pulls the keyboard off an editor. }
  if (Button = mbLeft) and TabStop and CanFocus and not Focused then
  begin
    Form := GetParentForm(Self);
    if (Form <> nil) and Form.Visible and Form.Enabled then SetFocus;
  end;
end;
{$ELSE}
function TTyCustomControl.GetClientWidth: Integer;
begin
  Result := Round(Width);
end;

function TTyCustomControl.GetClientHeight: Integer;
begin
  Result := Round(Height);
end;

function TTyCustomControl.ClientRect: TRect;
begin
  Result := Rect(0, 0, ClientWidth, ClientHeight);
end;

function TTyCustomControl.Focused: Boolean;
begin
  Result := IsFocused;
end;

procedure TTyCustomControl.Invalidate;
begin
  Repaint;
  { FMX DROPS A REPAINT ASKED FOR WHILE ITS FORM IS DRAWING, where the VCL
    and the LCL keep one asked for inside WM_PAINT: a handler that changes
    the option from inside a paint would leave the old frame standing until
    the mouse moved. Asked again once the scene has finished -- by a timer
    of this control's own, which dies with it (a call queued to the main
    thread can outlive the control it was queued for). }
  if FPainting then
  begin
    if FRepaintTimer = nil then
    begin
      FRepaintTimer := TTimer.Create(nil);
      FRepaintTimer.Enabled := False;
      FRepaintTimer.Interval := 1;
      FRepaintTimer.OnTimer := RepaintTimerFired;
    end;
    FRepaintTimer.Enabled := True;
  end;
end;

procedure TTyCustomControl.RepaintTimerFired(Sender: TObject);
begin
  FRepaintTimer.Enabled := False;
  Repaint;
end;

procedure TTyCustomControl.Painting;
begin
  inherited;
  FPainting := True;
  { FMX hands a control its opacity and leaves the drawing to apply it. }
  TyCanvasOpacity(Canvas, AbsoluteOpacity);
end;

procedure TTyCustomControl.AfterPaint;
begin
  TyCanvasOpacity(nil, 1);
  FPainting := False;
  inherited;
end;

function TTyCustomControl.GetCanFocus: Boolean;
begin
  { THE FOCUS RULE OF EVERY FRAMEWORK: none unless the host made the control
    a tab stop, and then by Tab or the left button. FMX would focus it on any
    press, and Windows once more as the right button comes up. (Where the
    platform asks for the context menu at the press -- macOS, and Windows
    before Delphi 12 -- it focuses before any press is heard here, and a tab
    stop takes focus on the right button too: FMX's own rule.) }
  Result := inherited GetCanFocus and TabStop and (FDown - [TMouseButton.mbLeft] = []);
end;

procedure TTyCustomControl.FormDeactivated(const Sender: TObject;
  const M: System.Messaging.TMessage);
begin
  { another window has the mouse, and the release will not come here }
  if (FDown <> []) and (Root <> nil) and (Root.GetObject = Sender) then EndPresses;
end;

procedure TTyCustomControl.EndPresses;
begin
  { FMX has no WM_CAPTURECHANGED to hand on. }
  FDown := [];
  ReleaseCapture;
  if not (csDestroying in ComponentState) then CaptureChanged;
end;

function TTyCustomControl.ContextPopupAt(const P: TPoint): Boolean;
begin
  Result := False;
  DoContextPopup(P, Result);
end;

function TTyCustomControl.ShowContextMenu(const ScreenPosition: TPointF): Boolean;
var
  P: TPointF;
  Shift: TShiftState;
begin
  { NO MENU: the right button's MouseUp follows and raises the event. }
  if PopupMenu = nil then Exit(inherited ShowContextMenu(ScreenPosition));
  { A MENU, which the platform shows in place of the MouseUp (Windows from
    Delphi 12 on) or in place of the MouseDown (macOS, and Windows before
    Delphi 12). A press that was heard ends here: the release, the context
    event, then the menu unless the event was taken -- a browser's order, and
    the LCL's. Where there was no press, the context event and the menu. }
  P := ScreenToLocal(ScreenPosition);
  if TMouseButton.mbRight in FDown then
  begin
    Shift := [ssRight];
    {$IFDEF MSWINDOWS}
    if GetKeyState(VK_SHIFT) < 0 then Include(Shift, ssShift);
    if GetKeyState(VK_CONTROL) < 0 then Include(Shift, ssCtrl);
    if GetKeyState(VK_MENU) < 0 then Include(Shift, ssAlt);
    {$ENDIF}
    FInMenu := True;
    try
      MouseUp(TMouseButton.mbRight, Shift, P.X, P.Y);
    finally
      FInMenu := False;
    end;
  end;
  FPointer := Point(Round(P.X), Round(P.Y));
  { a platform that still sends the MouseUp finds it done }
  FMenuUp := True;
  if not ContextPopupAt(FPointer) then inherited ShowContextMenu(ScreenPosition);
  Result := True;
end;

procedure TTyCustomControl.MouseDown(Button: TMouseButton; Shift: TShiftState; X,Y: Single);
begin
  FPointer := Point(Round(X), Round(Y));
  FMenuUp := False;
  Include(FDown, Button);
  MouseDown(Button, Shift, FPointer.X, FPointer.Y);
end;

procedure TTyCustomControl.MouseDown(Button: TMouseButton; Shift: TShiftState; X,Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
end;

procedure TTyCustomControl.MouseUp(Button: TMouseButton; Shift: TShiftState; X,Y: Single);
begin
  FPointer := Point(Round(X), Round(Y));
  if FMenuUp then
  begin
    { THE RELEASE OF A PRESS THE MENU TOOK. ShowContextMenu has ended the
      right button's, the host's OnMouseUp included; and where the menu
      opened in place of the press (macOS: Control and the left button) there
      was no press to end. }
    FMenuUp := False;
    ReleaseCapture;
    Exit;
  end;
  Exclude(FDown, Button);
  MouseUp(Button, Shift, FPointer.X, FPointer.Y);
  if (Button = TMouseButton.mbRight) and not FInMenu then ContextPopupAt(FPointer);
end;

procedure TTyCustomControl.MouseUp(Button: TMouseButton; Shift: TShiftState; X,Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
end;

procedure TTyCustomControl.MouseMove(Shift: TShiftState; X,Y: Single);
begin
  FPointer := Point(Round(X), Round(Y));
  FMenuUp := False;
  {$IFDEF MSWINDOWS}
  { THE BUTTON CAME UP WHERE THIS FORM DID NOT HEAR OF IT: no button in the
    move, and none down on the mouse itself -- a form the pointer leaves
    reports a move with no buttons at all, mid-drag too. }
  if (FDown <> []) and (Shift * [ssLeft, ssRight, ssMiddle] = [])
    and (GetKeyState(VK_LBUTTON) >= 0) and (GetKeyState(VK_RBUTTON) >= 0)
    and (GetKeyState(VK_MBUTTON) >= 0) then EndPresses;
  {$ENDIF}
  MouseMove(Shift, FPointer.X, FPointer.Y);
end;

procedure TTyCustomControl.MouseMove(Shift: TShiftState; X,Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);
end;

procedure TTyCustomControl.MouseWheel(Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean);
begin
  inherited;
  if not Handled then Handled := DoMouseWheel(Shift, WheelDelta, FPointer);
end;

function TTyCustomControl.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer;
  MousePos: TPoint): Boolean;
begin
  Result := False;
end;

procedure TTyCustomControl.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  inherited;
  if Key <> 0 then KeyDown(Key, Shift);
end;

procedure TTyCustomControl.KeyDown(var Key: Word; Shift: TShiftState);
begin
end;

procedure TTyCustomControl.DoContextPopup(MousePos: TPoint; var Handled: Boolean);
begin
end;
{$ENDIF}
end.
