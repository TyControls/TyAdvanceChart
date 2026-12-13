unit FMX.tyControls.Canvas;

{ The FMX canvas target and PNG and JPEG codecs. Link this unit to register them.
  The caller owns both bitmaps. Conversion replaces the destination's pixels.
  Native bitmaps store premultiplied colour, so low alpha can lose precision.
  TyDrawBitmapPart takes a rectangle of source pixels and a logical destination.
  TySaveJpeg expects an already composited image and a quality in 1..100. }

interface

uses
  System.Classes, System.Types, FMX.Graphics, tyControls.Bitmap;

procedure TyToBitmap(ASource: TTyBitmap; ADest: TBitmap);
procedure TyFromBitmap(ASource: TBitmap; ADest: TTyBitmap);
procedure TyDrawBitmapPart(ABmp: TTyBitmap; const ASrc: TRect; ACanvas: TCanvas; const ADest: TRect);
procedure TySaveJpeg(ABmp: TTyBitmap; AStream: TStream; AQuality: Integer);
{ The opacity of what is drawn on ACanvas from here on, until the next call:
  a control says its AbsoluteOpacity before it paints and nil, 1 after it.
  FMX leaves a control's opacity to the control's own drawing. }
procedure TyCanvasOpacity(ACanvas: TCanvas; AOpacity: Single);

implementation

uses
  System.SysUtils, System.Math, FMX.Types, FMX.Surfaces, FMX.Consts, tyControls.Painter
  {$IFDEF MSWINDOWS}, tyControls.TextSource.Gdi{$ELSE}, FMX.tyControls.TextSource{$ENDIF};

type
  TTyFMXCanvas = class(TTyCanvasTarget)
  public
    class function Accepts(ACanvas: TObject): Boolean; override;
    class function DeviceScale(ACanvas: TObject): TTyCanvasScale; override;
    class procedure Draw(ACanvas: TObject; ABitmap: TTyBitmap; AX, AY: Integer;
      AOpaque: Boolean); overload; override;
    class procedure Draw(ACanvas: TObject; ABitmap: TTyBitmap; const ARect: TRect;
      AOpaque: Boolean); overload; override;
  end;

  TTyFMXPng = class(TTyPngCodec)
  public
    class procedure LoadFromStream(AStream: TStream; ABitmap: TTyBitmap); override;
    class procedure SaveToStream(ABitmap: TTyBitmap; AStream: TStream); override;
  end;

  TTyFMXJpeg = class(TTyJpegCodec)
  public
    class procedure LoadFromStream(AStream: TStream; ABitmap: TTyBitmap); override;
    class procedure SaveToStream(ABitmap: TTyBitmap; AStream: TStream); override;
  end;

var
  GOpacityCanvas: TCanvas;
  GOpacity: Single = 1;

procedure TyCanvasOpacity(ACanvas: TCanvas; AOpacity: Single);
begin
  GOpacityCanvas := ACanvas;
  GOpacity := AOpacity;
end;

procedure CopyToBitmap(ASource: TTyBitmap; const ASrc: TRect; ADest: TBitmap; AOpaque: Boolean);
var
  y: Integer;
  data: TBitmapData;
  temp: TArray<TTyPixel>;
  row: PTyPixel;
begin
  ADest.SetSize(ASrc.Width, ASrc.Height);
  if ASrc.IsEmpty then Exit;
  if not ADest.Map(TMapAccess.Write, data) then
    raise ETyBitmap.Create('FMX bitmap could not be mapped for writing');
  try
    if data.PixelFormat <> TPixelFormat.BGRA then SetLength(temp, ASrc.Width);
    for y := 0 to ASrc.Height - 1 do
    begin
      if temp = nil then row := data.GetScanline(y) else row := @temp[0];
      ASource.CopyPremultipliedRow(ASrc.Left, ASrc.Top + y, ASrc.Width, row, AOpaque);
      if temp <> nil then
        ChangePixelFormat(row, data.GetScanline(y), ASrc.Width, TPixelFormat.BGRA, data.PixelFormat);
    end;
  finally
    ADest.Unmap(data);
  end;
end;

procedure ReadRow(ASrc: Pointer; AFormat: TPixelFormat; ADst: PTyPixel; AWidth: Integer);
begin
  if AFormat <> TPixelFormat.BGRA then
  begin
    ChangePixelFormat(ASrc, ADst, AWidth, AFormat, TPixelFormat.BGRA);
    ASrc := ADst;
  end;
  TyUnpremultiplyRow(ASrc, ADst, AWidth);
end;

procedure TyFromBitmap(ASource: TBitmap; ADest: TTyBitmap);
var
  y: Integer;
  data: TBitmapData;
begin
  ADest.SetSize(ASource.Width, ASource.Height);
  ADest.NoClip;
  if ASource.IsEmpty then Exit;
  if not ASource.Map(TMapAccess.Read, data) then
    raise ETyBitmap.Create('FMX bitmap could not be mapped for reading');
  try
    for y := 0 to ASource.Height - 1 do
      ReadRow(data.GetScanline(y), data.PixelFormat, ADest.ScanLine[y], ASource.Width);
  finally
    ASource.Unmap(data);
  end;
end;

procedure DrawPart(ABmp: TTyBitmap; const ASrc: TRect; ACanvas: TCanvas; const ADest: TRect;
  AOpaque: Boolean);
var
  native: TBitmap;
  opacity: Single;
begin
  if ASrc.IsEmpty or ADest.IsEmpty then Exit;
  if ACanvas = GOpacityCanvas then opacity := GOpacity else opacity := 1;
  native := TBitmap.Create;
  try
    CopyToBitmap(ABmp, ASrc, native, AOpaque);
    { Paint events already have a scene. FMX balances nested BeginScene calls
      and starts a scene here for an offscreen RenderTo. }
    if not ACanvas.BeginScene then Exit;
    try
      ACanvas.DrawBitmap(native, RectF(0, 0, native.Width, native.Height), TRectF.Create(ADest),
        opacity);
    finally
      ACanvas.EndScene;
    end;
  finally
    native.Free;
  end;
end;

procedure TyToBitmap(ASource: TTyBitmap; ADest: TBitmap);
begin
  CopyToBitmap(ASource, Rect(0, 0, ASource.Width, ASource.Height), ADest, False);
end;

procedure TyDrawBitmapPart(ABmp: TTyBitmap; const ASrc: TRect; ACanvas: TCanvas; const ADest: TRect);
begin
  if (ABmp = nil) or (ACanvas = nil) then Exit;
  DrawPart(ABmp, ASrc, ACanvas, TyCanvasRect(ACanvas, ADest), False);
end;

class function TTyFMXCanvas.Accepts(ACanvas: TObject): Boolean;
begin
  Result := ACanvas is TCanvas;
end;

class function TTyFMXCanvas.DeviceScale(ACanvas: TObject): TTyCanvasScale;
begin
  { THE NEXT WHOLE SCALE UP where the screen's is none (125%, 175%, 250%):
    the painter draws at whole scales only, and a picture with fewer pixels
    than the screen would be stretched over it. FMX scales this one down. }
  Result.Scale := TyDeviceScaleOf(Ceil(TCanvas(ACanvas).Scale - 0.001));
  Result.DeviceUnits := False;
end;

class procedure TTyFMXCanvas.Draw(ACanvas: TObject; ABitmap: TTyBitmap; AX, AY: Integer;
  AOpaque: Boolean);
begin
  Draw(ACanvas, ABitmap, Rect(AX, AY, AX + ABitmap.Width, AY + ABitmap.Height), AOpaque);
end;

class procedure TTyFMXCanvas.Draw(ACanvas: TObject; ABitmap: TTyBitmap; const ARect: TRect;
  AOpaque: Boolean);
begin
  DrawPart(ABitmap, Rect(0, 0, ABitmap.Width, ABitmap.Height), TCanvas(ACanvas), ARect, AOpaque);
end;

{ A codec surface does not require a canvas or a GPU texture. In particular
  a large export need not fit the maximum size of an FMX TBitmap. }
procedure LoadImage(AStream: TStream; ABitmap: TTyBitmap);
var
  surface: TBitmapSurface;
  part: TMemoryStream;
  y: Integer;
begin
  surface := TBitmapSurface.Create;
  part := nil;
  try
    { WIC and Quartz copy Size bytes from the current position. Present a
      stream starting at the signature when the image has a prefix. }
    if AStream.Position <> 0 then
    begin
      part := TMemoryStream.Create;
      part.CopyFrom(AStream, AStream.Size - AStream.Position);
      part.Position := 0;
      AStream := part;
    end;
    if not TBitmapCodecManager.LoadFromStream(AStream, surface) then
      raise ETyBitmapCodec.Create('FMX could not read the image');
    ABitmap.SetSize(surface.Width, surface.Height);
    for y := 0 to surface.Height - 1 do
      ReadRow(surface.Scanline[y], surface.PixelFormat, ABitmap.ScanLine[y], surface.Width);
  finally
    part.Free;
    surface.Free;
  end;
end;

procedure SaveImage(ABitmap: TTyBitmap; AStream: TStream; const AExtension: string;
  AParams: PBitmapCodecSaveParams);
var
  surface: TBitmapSurface;
  y: Integer;
begin
  surface := TBitmapSurface.Create;
  try
    surface.SetSize(ABitmap.Width, ABitmap.Height, TPixelFormat.BGRA);
    for y := 0 to ABitmap.Height - 1 do
      ABitmap.CopyPremultipliedRow(0, y, ABitmap.Width, surface.Scanline[y]);
    if not TBitmapCodecManager.SaveToStream(AStream, surface, AExtension, AParams) then
      raise ETyBitmapCodec.Create('FMX could not write ' + AExtension);
  finally
    surface.Free;
  end;
end;

class procedure TTyFMXPng.LoadFromStream(AStream: TStream; ABitmap: TTyBitmap);
begin
  LoadImage(AStream, ABitmap);
end;

class procedure TTyFMXPng.SaveToStream(ABitmap: TTyBitmap; AStream: TStream);
begin
  SaveImage(ABitmap, AStream, SPNGImageExtension, nil);
end;

class procedure TTyFMXJpeg.LoadFromStream(AStream: TStream; ABitmap: TTyBitmap);
begin
  LoadImage(AStream, ABitmap);
end;

procedure TySaveJpeg(ABmp: TTyBitmap; AStream: TStream; AQuality: Integer);
var
  params: TBitmapCodecSaveParams;
begin
  params.Quality := EnsureRange(AQuality, 1, 100);
  SaveImage(ABmp, AStream, SJPGImageExtension, @params);
end;

class procedure TTyFMXJpeg.SaveToStream(ABitmap: TTyBitmap; AStream: TStream);
begin
  TySaveJpeg(ABitmap, AStream, 90);
end;

initialization
  TyRegisterCanvasTarget(TTyFMXCanvas);
  TyRegisterBitmapCodec(TTyFMXPng);
  TyRegisterBitmapCodec(TTyFMXJpeg);

finalization
  TyUnregisterBitmapCodec(TTyFMXJpeg);
  TyUnregisterBitmapCodec(TTyFMXPng);
  TyUnregisterCanvasTarget(TTyFMXCanvas);

end.
