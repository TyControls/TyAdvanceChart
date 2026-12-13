{$I tyControls.Compiler.inc}
interface

uses
  System.SysUtils, System.Classes, System.Types, System.UITypes,
  {$IFDEF TY_VCL}
  Winapi.Messages, Vcl.Controls, Vcl.Graphics, Vcl.tyControls.Controller,
  {$ELSE}
  FMX.Controls, FMX.Types, FMX.Graphics, FMX.tyControls.Controller,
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
    {$IFDEF TY_FMX}FPointer: TPoint;{$ENDIF}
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
    {$ELSE}
    procedure DoMouseLeave; override;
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

{$IFDEF MSWINDOWS}
uses Winapi.Windows;
{$ENDIF}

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
  {$ENDIF}
  ActiveController.RegisterStyleable(Self);
end;

destructor TTyCustomControl.Destroy;
begin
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

procedure TTyCustomControl.WMCaptureChanged(var Message: TMessage);
begin
  inherited;
  if not (csDestroying in ComponentState) then CaptureChanged;
end;

procedure TTyCustomControl.WMGetDlgCode(var Message: TMessage);
begin
  inherited;
  Message.Result := Message.Result or DLGC_WANTARROWS;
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
end;

procedure TTyCustomControl.MouseDown(Button: TMouseButton; Shift: TShiftState; X,Y: Single);
begin
  FPointer := Point(Round(X), Round(Y));
  MouseDown(Button, Shift, FPointer.X, FPointer.Y);
end;

procedure TTyCustomControl.MouseDown(Button: TMouseButton; Shift: TShiftState; X,Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
end;

procedure TTyCustomControl.MouseUp(Button: TMouseButton; Shift: TShiftState; X,Y: Single);
var Handled: Boolean;
begin
  FPointer := Point(Round(X), Round(Y));
  MouseUp(Button, Shift, FPointer.X, FPointer.Y);
  if Button = TMouseButton.mbRight then
  begin
    Handled := False;
    DoContextPopup(FPointer, Handled);
  end;
end;

procedure TTyCustomControl.MouseUp(Button: TMouseButton; Shift: TShiftState; X,Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
end;

procedure TTyCustomControl.MouseMove(Shift: TShiftState; X,Y: Single);
begin
  FPointer := Point(Round(X), Round(Y));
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
