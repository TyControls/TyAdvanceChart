unit Vcl.tyControls.Canvas;

{ The VCL canvas target and PNG and JPEG codecs. Link this unit to register them.
  The caller owns both bitmaps. Conversion replaces the destination's pixels.
  Native bitmaps store premultiplied colour, so low alpha can lose precision.
  TyDrawBitmapPart takes a rectangle of source pixels and a logical destination.
  TySaveJpeg expects an already composited image and a quality in 1..100. }

{$POINTERMATH ON}

interface

uses
  System.Classes, System.Types, Winapi.Windows, Vcl.Graphics, tyControls.Bitmap;

procedure TyToBitmap(ASource: TTyBitmap; ADest: TBitmap);
procedure TyFromBitmap(ASource: TBitmap; ADest: TTyBitmap);
procedure TyDrawBitmapPart(ABmp: TTyBitmap; const ASrc: TRect; ACanvas: TCanvas; const ADest: TRect);
procedure TySaveJpeg(ABmp: TTyBitmap; AStream: TStream; AQuality: Integer);

implementation

uses
  System.SysUtils, System.Math, Vcl.Controls, Vcl.Imaging.pngimage, Vcl.Imaging.jpeg,
  tyControls.Painter, tyControls.TextSource.Gdi;

type
  TTyVclCanvas = class(TTyCanvasTarget)
  public
    class function Accepts(ACanvas: TObject): Boolean; override;
    class function DeviceScale(ACanvas: TObject): TTyCanvasScale; override;
    class procedure Draw(ACanvas: TObject; ABitmap: TTyBitmap; AX, AY: Integer;
      AOpaque: Boolean); overload; override;
    class procedure Draw(ACanvas: TObject; ABitmap: TTyBitmap; const ARect: TRect;
      AOpaque: Boolean); overload; override;
    class function ReadTextGround(ACanvas: TObject; const ARect: TRect): TTyBitmap; override;
  end;

  TTyVclPng = class(TTyPngCodec)
  public
    class procedure LoadFromStream(AStream: TStream; ABitmap: TTyBitmap); override;
    class procedure SaveToStream(ABitmap: TTyBitmap; AStream: TStream); override;
  end;

  TTyVclJpeg = class(TTyJpegCodec)
  public
    class procedure LoadFromStream(AStream: TStream; ABitmap: TTyBitmap); override;
    class procedure SaveToStream(ABitmap: TTyBitmap; AStream: TStream); override;
  end;

procedure CopyToBitmap(ASource: TTyBitmap; const ASrc: TRect; ADest: TBitmap; AOpaque: Boolean);
var
  y: Integer;
begin
  ADest.Transparent := False;
  ADest.PixelFormat := pf32bit;
  { Setting AlphaFormat can change the current pixels. Do it before filling. }
  ADest.AlphaFormat := afPremultiplied;
  ADest.SetSize(ASrc.Width, ASrc.Height);
  for y := 0 to ASrc.Height - 1 do
    ASource.CopyPremultipliedRow(ASrc.Left, ASrc.Top + y, ASrc.Width, ADest.ScanLine[y], AOpaque);
end;

procedure TyFromBitmap(ASource: TBitmap; ADest: TTyBitmap);
var
  temp: TBitmap;
  x, y: Integer;
  opaque, keyed: Boolean;
  key: Cardinal;
  row: PTyPixel;
begin
  ADest.SetSize(ASource.Width, ASource.Height);
  ADest.NoClip;
  if ASource.Empty then Exit;
  opaque := (ASource.PixelFormat <> pf32bit) or (ASource.AlphaFormat = afIgnored);
  keyed := opaque and ASource.Transparent;
  if keyed then key := ColorToRGB(ASource.TransparentColor) else key := 0;
  temp := nil;
  try
    if ASource.PixelFormat <> pf32bit then
    begin
      temp := TBitmap.Create;
      temp.Assign(ASource);
      temp.PixelFormat := pf32bit;
      ASource := temp;
    end;
    for y := 0 to ASource.Height - 1 do
    begin
      row := ADest.ScanLine[y];
      TyUnpremultiplyRow(ASource.ScanLine[y], row, ASource.Width, opaque);
      if keyed then
        for x := 0 to ASource.Width - 1 do
          if RGB(row[x].red, row[x].green, row[x].blue) = key then row[x].alpha := 0;
    end;
  finally
    temp.Free;
  end;
end;

procedure DrawPart(ABmp: TTyBitmap; const ASrc: TRect; ACanvas: TCanvas; const ADest: TRect;
  AOpaque: Boolean);
var
  native: TBitmap;
begin
  if ASrc.IsEmpty or ADest.IsEmpty then Exit;
  native := TBitmap.Create;
  try
    CopyToBitmap(ABmp, ASrc, native, AOpaque);
    ACanvas.StretchDraw(ADest, native);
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

class function TTyVclCanvas.Accepts(ACanvas: TObject): Boolean;
begin
  Result := ACanvas is TCanvas;
end;

class function TTyVclCanvas.DeviceScale(ACanvas: TObject): TTyCanvasScale;
begin
  { A VCL control already lays out its bounds in device pixels, including
    when per-monitor DPI scaling is enabled. }
  Result.Scale := 1;
  Result.DeviceUnits := False;
end;

class procedure TTyVclCanvas.Draw(ACanvas: TObject; ABitmap: TTyBitmap; AX, AY: Integer;
  AOpaque: Boolean);
begin
  Draw(ACanvas, ABitmap, Rect(AX, AY, AX + ABitmap.Width, AY + ABitmap.Height), AOpaque);
end;

class procedure TTyVclCanvas.Draw(ACanvas: TObject; ABitmap: TTyBitmap; const ARect: TRect;
  AOpaque: Boolean);
begin
  DrawPart(ABitmap, Rect(0, 0, ABitmap.Width, ABitmap.Height), TCanvas(ACanvas), ARect, AOpaque);
end;

class function TTyVclCanvas.ReadTextGround(ACanvas: TObject; const ARect: TRect): TTyBitmap;
var
  dc: HDC;
  dib: TDIBSection;
  snap: TBitmap;
begin
  Result := nil;
  if not (ACanvas is TControlCanvas) then Exit;
  dc := TCanvas(ACanvas).Handle;
  { As in TyControls' TyCanvasHoldsOpaquePaint, a 32-bit DIB may be a
    transparent picture. Reading it as opaque would leave a black box. }
  if GetObjectType(dc) = OBJ_MEMDC then
  begin
    if GetObject(GetCurrentObject(dc, OBJ_BITMAP), SizeOf(dib), @dib) = 0 then Exit;
    if (dib.dsBm.bmBits <> nil) and (dib.dsBm.bmBitsPixel = 32) then Exit;
  end;
  snap := TBitmap.Create;
  try
    snap.PixelFormat := pf32bit;
    snap.SetSize(ARect.Width, ARect.Height);
    if not BitBlt(snap.Canvas.Handle, 0, 0, snap.Width, snap.Height,
      dc, ARect.Left, ARect.Top, SRCCOPY) then Exit;
    Result := TTyBitmap.Create;
    try
      TyFromBitmap(snap, Result);
    except
      Result.Free;
      raise;
    end;
  finally
    snap.Free;
  end;
end;

{ TPngImage stores RGB in BGR order and the alpha in a separate plane.
  Keeping the planes separate until the copy preserves straight RGBA. }
class procedure TTyVclPng.LoadFromStream(AStream: TStream; ABitmap: TTyBitmap);
var
  png: TPngImage;
  temp: TBitmap;
  x, y: Integer;
  rgb, alpha: PByte;
  row: PTyPixel;
begin
  png := TPngImage.Create;
  try
    png.LoadFromStream(AStream);
    if png.Header.ColorType <> COLOR_RGBALPHA then
    begin
      { Let VCL resolve palettes, greyscale and colour-key transparency. }
      temp := TBitmap.Create;
      try
        temp.Assign(png);
        TyFromBitmap(temp, ABitmap);
      finally
        temp.Free;
      end;
      Exit;
    end;
    ABitmap.SetSize(png.Width, png.Height);
    for y := 0 to png.Height - 1 do
    begin
      rgb := png.ScanLine[y];
      alpha := PByte(png.AlphaScanLine[y]);
      row := ABitmap.ScanLine[y];
      for x := 0 to png.Width - 1 do
      begin
        row[x] := TyPixel(rgb[2], rgb[1], rgb[0], alpha[x]);
        Inc(rgb, 3);
      end;
    end;
  finally
    png.Free;
  end;
end;

class procedure TTyVclPng.SaveToStream(ABitmap: TTyBitmap; AStream: TStream);
var
  png: TPngImage;
  x, y: Integer;
  rgb, alpha: PByte;
  row: PTyPixel;
begin
  png := TPngImage.CreateBlank(COLOR_RGBALPHA, 8, ABitmap.Width, ABitmap.Height);
  try
    for y := 0 to ABitmap.Height - 1 do
    begin
      rgb := png.ScanLine[y];
      alpha := PByte(png.AlphaScanLine[y]);
      row := ABitmap.ScanLine[y];
      for x := 0 to ABitmap.Width - 1 do
      begin
        rgb[0] := row[x].blue;
        rgb[1] := row[x].green;
        rgb[2] := row[x].red;
        alpha[x] := row[x].alpha;
        Inc(rgb, 3);
      end;
    end;
    png.SaveToStream(AStream);
  finally
    png.Free;
  end;
end;

class procedure TTyVclJpeg.LoadFromStream(AStream: TStream; ABitmap: TTyBitmap);
var
  jpeg: TJPEGImage;
  temp: TBitmap;
begin
  jpeg := TJPEGImage.Create;
  try
    jpeg.LoadFromStream(AStream);
    temp := TBitmap.Create;
    try
      temp.Assign(jpeg);
      TyFromBitmap(temp, ABitmap);
    finally
      temp.Free;
    end;
  finally
    jpeg.Free;
  end;
end;

procedure TySaveJpeg(ABmp: TTyBitmap; AStream: TStream; AQuality: Integer);
var
  jpeg: TJPEGImage;
  temp: TBitmap;
begin
  temp := TBitmap.Create;
  try
    TyToBitmap(ABmp, temp);
    jpeg := TJPEGImage.Create;
    try
      jpeg.Assign(temp);
      jpeg.CompressionQuality := EnsureRange(AQuality, 1, 100);
      jpeg.SaveToStream(AStream);
    finally
      jpeg.Free;
    end;
  finally
    temp.Free;
  end;
end;

class procedure TTyVclJpeg.SaveToStream(ABitmap: TTyBitmap; AStream: TStream);
begin
  TySaveJpeg(ABitmap, AStream, 90);
end;

initialization
  TyRegisterCanvasTarget(TTyVclCanvas);
  TyRegisterBitmapCodec(TTyVclPng);
  TyRegisterBitmapCodec(TTyVclJpeg);

finalization
  TyUnregisterBitmapCodec(TTyVclJpeg);
  TyUnregisterBitmapCodec(TTyVclPng);
  TyUnregisterCanvasTarget(TTyVclCanvas);

end.
