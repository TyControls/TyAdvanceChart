unit tyControls.PaintCache;
{ The static layer is a straight-alpha bitmap, never a framework-owned
  canvas. No upload or pixel format conversion until the final blit. }
interface
uses System.Types, tyControls.Bitmap, tyControls.Painter;

type
  TTyPaintCache = class
  private
    FBitmap: TTyBitmap;
    FScale, FWidth, FHeight: Integer;
    FValid: Boolean;
  public
    destructor Destroy; override;
    procedure Drop;
    function NeedsRender(W, H: Integer; const Scale: TTyCanvasScale): Boolean;
    function Canvas: TObject;
    procedure Blit(ACanvas: TObject);
    property Bitmap: TTyBitmap read FBitmap;
  end;

implementation

type
  TCacheTarget = class(TTyCanvasTarget)
    class function Accepts(ACanvas: TObject): Boolean; override;
    class function DeviceScale(ACanvas: TObject): TTyCanvasScale; override;
    class procedure Draw(ACanvas: TObject; ABitmap: TTyBitmap; AX, AY: Integer;
      AOpaque: Boolean); overload; override;
    class procedure Draw(ACanvas: TObject; ABitmap: TTyBitmap; const ARect: TRect;
      AOpaque: Boolean); overload; override;
  end;

destructor TTyPaintCache.Destroy;
begin
  FBitmap.Free;
  inherited;
end;

procedure TTyPaintCache.Drop;
begin
  FValid := False;
end;

function TTyPaintCache.NeedsRender(W, H: Integer; const Scale: TTyCanvasScale): Boolean;
begin
  Result := not FValid or (FWidth <> W) or (FHeight <> H) or (FScale <> Scale.Scale);
  if not Result then Exit;
  if FBitmap = nil then FBitmap := TTyBitmap.Create;
  FWidth := W;
  FHeight := H;
  FScale := Scale.Scale;
  FBitmap.SetSize(W * FScale, H * FScale);
  FValid := True;
end;

function TTyPaintCache.Canvas: TObject;
begin
  Result := Self;
end;

procedure TTyPaintCache.Blit(ACanvas: TObject);
begin
  TyDrawRasterBitmap(ACanvas, Rect(0, 0, FWidth, FHeight), FBitmap, False);
end;

class function TCacheTarget.Accepts(ACanvas: TObject): Boolean;
begin
  Result := ACanvas is TTyPaintCache;
end;

class function TCacheTarget.DeviceScale(ACanvas: TObject): TTyCanvasScale;
begin
  Result.Scale := TTyPaintCache(ACanvas).FScale;
  Result.DeviceUnits := True;
end;

class procedure TCacheTarget.Draw(ACanvas: TObject; ABitmap: TTyBitmap; AX, AY: Integer;
  AOpaque: Boolean);
begin
  TTyPaintCache(ACanvas).FBitmap.PutImage(AX, AY, ABitmap, tydmSet);
end;

class procedure TCacheTarget.Draw(ACanvas: TObject; ABitmap: TTyBitmap; const ARect: TRect;
  AOpaque: Boolean);
begin
  TTyPaintCache(ACanvas).FBitmap.StretchPutImage(ARect, ABitmap, tydmSet);
end;

initialization
  TyRegisterCanvasTarget(TCacheTarget);
finalization
  TyUnregisterCanvasTarget(TCacheTarget);
end.
