procedure Check(ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then raise Exception.Create(AMessage);
end;

procedure CheckPixel(AImg: TTyBitmap; AX, AY, R, G, B, A: Integer; ATolerance: Integer = 0);
var
  c: TTyPixel;
begin
  c := AImg.GetPixel(AX, AY);
  Check((Abs(c.red - R) <= ATolerance) and (Abs(c.green - G) <= ATolerance)
    and (Abs(c.blue - B) <= ATolerance) and (c.alpha = A),
    Format('Pixel (%d,%d) expected (%d,%d,%d,%d) got (%d,%d,%d,%d)',
      [AX, AY, R, G, B, A, c.red, c.green, c.blue, c.alpha]));
end;

procedure CheckNative(ABitmap: TBitmap); forward;
procedure CheckFramework; forward;

procedure CheckConversion;
var
  src, dst: TTyBitmap;
  native: TBitmap;
begin
  src := TTyBitmap.Create(3, 2);
  dst := TTyBitmap.Create(3, 2);
  native := TBitmap.Create;
  try
    src.SetPixel(0, 0, TyPixel(221, 90, 17, 255));
    src.SetPixel(1, 1, TyPixel(254, 128, 40, 128));
    TyToBitmap(src, native);
    Check((native.Width = 3) and (native.Height = 2), 'Native bitmap size');
    CheckNative(native);
    dst.ClipRect := Rect(1, 1, 2, 2);
    TyFromBitmap(native, dst);
    Check(dst.ClipRect = Rect(0, 0, 3, 2), 'Old clip survived conversion');
    CheckPixel(dst, 0, 0, 221, 90, 17, 255);
    CheckPixel(dst, 1, 1, 254, 128, 40, 128, 1);
    CheckPixel(dst, 2, 0, 0, 0, 0, 0);
    src.SetSize(0, 0);
    TyToBitmap(src, native);
    TyFromBitmap(native, dst);
    Check((dst.Width = 0) and (dst.Height = 0), 'Empty bitmap conversion');
  finally
    native.Free;
    dst.Free;
    src.Free;
  end;
end;

procedure CheckCanvas;
var
  src, dst: TTyBitmap;
  native: TBitmap;
  p: TTyPainter;
  sc: TTyCanvasScale;
begin
  native := TBitmap.Create;
  src := TTyBitmap.Create(4, 3, TyPixel(245, 33, 46, 255));
  dst := TTyBitmap.Create(16, 12, TyPixel(0, 0, 255, 255));
  p := TTyPainter.Create;
  try
    TyToBitmap(dst, native);
    sc := TyCanvasDeviceScale(native.Canvas);
    Check((sc.Scale = 1) and not sc.DeviceUnits, 'Unexpected offscreen device scale');
    src.FillRect(Rect(1, 1, 3, 3), TyPixel(0, 255, 0, 128));
    TyDrawBitmapPart(src, Rect(1, 1, 3, 3), native.Canvas, Rect(2, 3, 8, 7));
    TyFromBitmap(native, dst);
    CheckPixel(dst, 1, 4, 0, 0, 255, 255);
    CheckPixel(dst, 3, 4, 0, 128, 127, 255, 1);
    CheckPixel(dst, 6, 5, 0, 128, 127, 255, 1);
    CheckPixel(dst, 8, 4, 0, 0, 255, 255);
    TyRegisterRasterCanvas(native.Canvas, 2);
    try
      TyDrawBitmapPart(src, Rect(1, 1, 3, 3), native.Canvas, Rect(5, 1, 6, 2));
      TyDrawRasterBitmap(native.Canvas, Rect(5, 3, 7, 5), src, True);
    finally
      TyUnregisterRasterCanvas(native.Canvas);
    end;
    TyFromBitmap(native, dst);
    CheckPixel(dst, 10, 2, 0, 128, 127, 255, 1);
    CheckPixel(dst, 10, 6, 245, 33, 46, 255);
    CheckPixel(dst, 11, 7, 0, 255, 0, 255);
    sc.Scale := 2;
    sc.DeviceUnits := False;
    p.BeginPaintScaled(native.Canvas, Rect(2, 8, 7, 11), 96, sc);
    try
      p.Bitmap.Fill(TyPixel(25, 60, 90, 255));
    finally
      p.EndPaint;
    end;
    TyFromBitmap(native, dst);
    CheckPixel(dst, 3, 9, 25, 60, 90, 255);
    CheckPixel(dst, 7, 9, 0, 0, 255, 255);
    { BGRABitmap's DrawPart repeats pixels beyond the source edges. }
    TyDrawBitmapPart(src, Rect(-1, -1, 2, 1), native.Canvas, Rect(11, 9, 14, 11));
    TyFromBitmap(native, dst);
    CheckPixel(dst, 11, 9, 245, 33, 46, 255);
    CheckPixel(dst, 13, 9, 0, 128, 127, 255, 1);
    CheckPixel(dst, 13, 10, 245, 33, 46, 255);
  finally
    p.Free;
    native.Free;
    dst.Free;
    src.Free;
  end;
end;

procedure CheckCodecs;
const
  Prefix: Cardinal = $ABCDEF01;
var
  src, dst: TTyBitmap;
  stream: TMemoryStream;
  jpeg, png: TTyBitmapCodecClass;
  n: Int64;
begin
  png := TyBitmapCodecFor('png');
  jpeg := TyBitmapCodecFor('jpeg');
  Check(png <> nil, 'Missing PNG decoder');
  Check(jpeg <> nil, 'Missing JPEG decoder');
  src := TTyBitmap.Create(32, 24);
  stream := TMemoryStream.Create;
  try
    stream.WriteBuffer(Prefix, SizeOf(Prefix));
    Check(not png.Recognizes(stream) and not jpeg.Recognizes(stream), 'Empty stream accepted');
    src.SetPixel(0, 0, TyPixel(255, 72, 16, 255));
    src.SetPixel(31, 23, TyPixel(255, 128, 0, 128));
    src.SaveToStreamAsPng(stream);
    Check(PCardinal(stream.Memory)^ = Prefix, 'PNG overwrote prefix');
    stream.Position := SizeOf(Prefix);
    Check(png.Recognizes(stream) and not jpeg.Recognizes(stream), 'Invalid PNG signature');
    Check(stream.Position = SizeOf(Prefix), 'PNG probe moved the stream');
    dst := TTyBitmap.Create(stream);
    try
      Check((dst.Width = 32) and (dst.Height = 24), 'PNG dimensions');
      CheckPixel(dst, 0, 0, 255, 72, 16, 255);
      CheckPixel(dst, 31, 23, 255, 128, 0, 128, 1);
      CheckPixel(dst, 2, 2, 0, 0, 0, 0);
    finally
      dst.Free;
    end;
    stream.Size := SizeOf(Prefix);
    stream.Position := SizeOf(Prefix);
    src.Fill(TyPixel(228, 72, 22, 255));
    src.FillRect(Rect(16, 0, 32, 24), TyPixel(15, 58, 206, 255));
    TySaveJpeg(src, stream, 97);
    Check(PCardinal(stream.Memory)^ = Prefix, 'JPEG overwrote prefix');
    stream.Position := SizeOf(Prefix);
    Check(jpeg.Recognizes(stream) and not png.Recognizes(stream), 'Invalid JPEG signature');
    Check(stream.Position = SizeOf(Prefix), 'JPEG probe moved the stream');
    dst := TTyBitmap.Create(stream);
    try
      Check((dst.Width = 32) and (dst.Height = 24), 'JPEG dimensions');
      CheckPixel(dst, 3, 9, 228, 72, 22, 255, 4);
      CheckPixel(dst, 26, 9, 15, 58, 206, 255, 4);
    finally
      dst.Free;
    end;
    n := stream.Size - SizeOf(Prefix);
    stream.Clear;
    TySaveJpeg(src, stream, 5);
    Check(stream.Size < n, 'JPEG quality ignored');
    stream.Clear;
    src.SaveToStreamAs(stream, 'jpeg');
    stream.Position := 0;
    Check(jpeg.Recognizes(stream), 'No default JPEG writer');
  finally
    stream.Free;
    src.Free;
  end;
end;

procedure RunTests;
begin
  try
    Check(TyTextSource <> nil, 'Missing text source');
    CheckConversion;
    CheckCanvas;
    CheckCodecs;
    CheckFramework;
    Writeln('CANVAS OK');
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ' ', E.Message);
      ExitCode := 1;
    end;
  end;
end;
