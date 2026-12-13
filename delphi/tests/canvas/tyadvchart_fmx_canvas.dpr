program tyadvchart_fmx_canvas;

{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.Classes, System.Types,
  FMX.Forms, FMX.Graphics, tyControls.Bitmap, tyControls.Painter, tyControls.TextSource,
  FMX.tyControls.Canvas, FMX.tyControls.TextSource
  {$IFDEF MSWINDOWS}, tyControls.TextSource.Gdi{$ENDIF};

{$I tyadvchart_canvas.inc}

procedure CheckNative(ABitmap: TBitmap);
var
  data: TBitmapData;
begin
  Check(ABitmap.Map(TMapAccess.Read, data), 'Read mapping failed');
  try
    Check(data.GetPixel(0, 0) = $FFDD5A11, 'FMX top row');
    Check(data.GetPixel(1, 1) = $807F4014, 'FMX premultiplied pixel');
  finally
    ABitmap.Unmap(data);
  end;
end;

procedure CheckFramework;
var
  native: TBitmap;
  img: TTyBitmap;
  sc: TTyCanvasScale;
begin
  {$IFDEF MSWINDOWS}
  Check(TyTextSource is TTyGdiTextSource, 'Portable FMX text displaced the Windows source');
  {$ENDIF}
  native := TBitmap.Create(16, 12);
  img := TTyBitmap.Create(4, 4, TyPixel(255, 0, 0, 255));
  try
    native.BitmapScale := 2;
    native.Clear($FF0000FF);
    sc := TyCanvasDeviceScale(native.Canvas);
    Check((sc.Scale = 2) and not sc.DeviceUnits, 'FMX bitmap scale');
    Check(native.Canvas.BeginScene, 'Could not start scene');
    try
      TyDrawRasterBitmap(native.Canvas, Rect(2, 2, 4, 4), img, False);
      Check(native.Canvas.BeginSceneCount = 1, 'FMX scene lifetime');
    finally
      native.Canvas.EndScene;
    end;
    TyFromBitmap(native, img);
    CheckPixel(img, 2, 2, 0, 0, 255, 255);
    CheckPixel(img, 5, 5, 255, 0, 0, 255);
    CheckPixel(img, 8, 8, 0, 0, 255, 255);
  finally
    img.Free;
    native.Free;
  end;
end;

begin
  Application.Initialize;
  RunTests;
end.
