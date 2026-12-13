unit tyControls.ControllerSupport;
interface

uses System.Classes;

type
  ITyRepaintHost = interface
    ['{6E10A046-DBBF-478D-AF7D-C48A9B1F6030}']
    procedure Invalidate;
  end;

  { The controller notifies in reverse registration order. A listener may
    remove itself or other callbacks while handling a change. }
  TMethodList = class
  private
    FItems: TArray<TMethod>;
  public
    procedure Add(const AMethod: TMethod);
    procedure Remove(const AMethod: TMethod);
    procedure CallNotifyEvents(Sender: TObject);
  end;

function TyPlatformFontName: string;

implementation

{$IFDEF MSWINDOWS}
uses Winapi.Windows;
{$ENDIF}

function TyPlatformFontName: string;
{$IFDEF MSWINDOWS}
var Metrics: TNonClientMetrics;
begin
  { Match Screen.SystemFont on Lazarus and Screen.MessageFont on VCL.
    The Windows UI face depends on the user's language. }
  Metrics := Default(TNonClientMetrics);
  Metrics.cbSize := SizeOf(Metrics);
  if SystemParametersInfo(SPI_GETNONCLIENTMETRICS, 0, @Metrics, 0) then
    Result := Metrics.lfMessageFont.lfFaceName
  else Result := '';
end;
{$ELSE}
begin
  Result := 'PingFang SC';
end;
{$ENDIF}

procedure TMethodList.Add(const AMethod: TMethod);
begin
  SetLength(FItems, Length(FItems) + 1);
  FItems[High(FItems)] := AMethod;
end;

procedure TMethodList.Remove(const AMethod: TMethod);
var I: Integer;
begin
  for I := High(FItems) downto 0 do
    if FItems[I] = AMethod then
      Delete(FItems, I, 1);
end;

procedure TMethodList.CallNotifyEvents(Sender: TObject);
var
  Snapshot: TArray<TMethod>;
  I, J: Integer;
begin
  Snapshot := Copy(FItems);
  for I := High(Snapshot) downto 0 do
    for J := High(FItems) downto 0 do
      if Snapshot[I] = FItems[J] then
      begin
        TNotifyEvent(Snapshot[I])(Sender);
        Break;
      end;
end;
end.
