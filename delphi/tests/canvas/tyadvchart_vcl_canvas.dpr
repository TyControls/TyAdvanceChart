program tyadvchart_vcl_canvas;

{$APPTYPE CONSOLE}
{$POINTERMATH ON}

uses
  System.SysUtils, System.Classes, System.Types,
  Vcl.Graphics, Vcl.Controls, tyControls.Bitmap, tyControls.Painter, tyControls.TextSource,
  tyControls.TextSource.Gdi, Vcl.tyControls.Canvas;

{$I tyadvchart_canvas.inc}

procedure CheckNative(ABitmap: TBitmap);
begin
  Check((ABitmap.PixelFormat = pf32bit) and (ABitmap.AlphaFormat = afPremultiplied),
    'VCL alpha format');
  Check(PCardinal(ABitmap.ScanLine[0])^ = $FFDD5A11, 'VCL top row');
  Check(PCardinal(ABitmap.ScanLine[1])[1] = $807F4014, 'VCL premultiplied pixel');
end;

procedure CheckFramework;
var
  native: TBitmap;
  canvas: TControlCanvas;
  img: TTyBitmap;
  p: TTyPainter;
begin
  native := TBitmap.Create;
  canvas := TControlCanvas.Create;
  img := TTyBitmap.Create;
  p := TTyPainter.Create;
  try
    native.PixelFormat := pf24bit;
    native.SetSize(64, 44);
    native.Canvas.Brush.Color := clRed;
    native.Canvas.FillRect(Rect(0, 0, 64, 44));
    native.Canvas.Brush.Color := clBlue;
    native.Canvas.FillRect(Rect(10, 10, 64, 44));
    TyFromBitmap(native, img);
    Check(native.PixelFormat = pf24bit, 'Changed the pixel format of the source');
    CheckPixel(img, 0, 0, 255, 0, 0, 255);
    CheckPixel(img, 63, 43, 0, 0, 255, 255);

    { As a control painted into an opaque, double-buffered surface. }
    canvas.Handle := native.Canvas.Handle;
    TyDesktopClearTypeForceForTest(1);
    p.BeginPaint(canvas, Rect(10, 10, 60, 38), 96);
    try
      p.Bitmap.SetPixel(5, 6, TyPixel(0, 255, 0, 128));
      p.DrawText(Rect(2, 4, 46, 24), 'A', 'Arial', 10, 400, $FFFFFFFF,
        taRightJustify, tlTop, False);
      CheckPixel(p.Bitmap, 1, 5, 0, 0, 0, 0);
      CheckPixel(p.Bitmap, 3, 5, 0, 0, 255, 255);
      CheckPixel(p.Bitmap, 5, 6, 0, 128, 127, 255);
    finally
      p.EndPaint;
    end;
    canvas.Handle := 0;
    native.PixelFormat := pf32bit;
    canvas.Handle := native.Canvas.Handle;
    p.BeginPaint(canvas, Rect(0, 0, 50, 28), 96);
    try
      p.DrawText(Rect(2, 4, 46, 24), 'A', 'Arial', 10, 400, $FFFFFFFF,
        taRightJustify, tlTop, False);
      CheckPixel(p.Bitmap, 3, 5, 0, 0, 0, 0);
    finally
      p.EndPaint;
    end;
  finally
    TyDesktopClearTypeForceForTest(-1);
    canvas.Handle := 0;
    p.Free;
    img.Free;
    canvas.Free;
    native.Free;
  end;
end;

begin
  RunTests;
end.
