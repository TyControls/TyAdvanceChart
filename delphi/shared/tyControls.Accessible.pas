unit tyControls.Accessible;
{ The chart can still expose its logical accessibility tree to application
  code. There is no native accessibility provider on Delphi yet. }
interface

uses System.Types, System.Classes;

type
  TLazAccessibilityRole = (larChart, larListBox, larListItem, larGroup, larButton,
    larCheckBox, larTrackBar, larToolBar, larToolBarButton);
  TLazAccessibleObject = class;
  TTyAccObjectArray = array of TLazAccessibleObject;
  TLazAccessibleObject = class
  private
    FChildren: TTyAccObjectArray;
  public
    Position: TPoint;
    Size: TSize;
    AccessibleRole: TLazAccessibilityRole;
    AccessibleName, AccessibleDescription, AccessibleValue: string;
    procedure ClearChildAccessibleObjects;
    destructor Destroy; override;
  end;

  ITyAccessibleHost = interface
    ['{5992D03A-DB38-41C5-8B36-D2FFAE407B61}']
    procedure AccessibleSync;
    function AccessibleFocusedChild: TLazAccessibleObject;
    function AccessibleSelected(AObj: TLazAccessibleObject): Boolean;
    function AccessibleTakeFocus(AObj: TLazAccessibleObject): Boolean;
  end;

  TTyAccessibleLink = class
  public
    constructor Create(AOwner: TComponent);
    function InUse: Boolean;
    procedure Attach;
    procedure Detach;
    procedure NotifyFocus(AItem: TLazAccessibleObject);
    procedure NotifyReorder;
  end;

function TyAccAddChildren(Parent: TLazAccessibleObject; Count: Integer): TTyAccObjectArray;

implementation

procedure TLazAccessibleObject.ClearChildAccessibleObjects;
var Child: TLazAccessibleObject;
begin
  for Child in FChildren do Child.Free;
  FChildren := nil;
end;

destructor TLazAccessibleObject.Destroy;
begin
  ClearChildAccessibleObjects;
  inherited;
end;

function TyAccAddChildren(Parent: TLazAccessibleObject; Count: Integer): TTyAccObjectArray;
var I: Integer;
begin
  Parent.ClearChildAccessibleObjects;
  SetLength(Parent.FChildren, Count);
  for I := 0 to Count-1 do Parent.FChildren[I] := TLazAccessibleObject.Create;
  Result := Parent.FChildren;
end;

constructor TTyAccessibleLink.Create(AOwner: TComponent);
begin
  inherited Create;
end;

function TTyAccessibleLink.InUse: Boolean;
begin
  Result := False;
end;

procedure TTyAccessibleLink.Attach;
begin
end;

procedure TTyAccessibleLink.Detach;
begin
end;

procedure TTyAccessibleLink.NotifyFocus(AItem: TLazAccessibleObject);
begin
end;

procedure TTyAccessibleLink.NotifyReorder;
begin
end;
end.
