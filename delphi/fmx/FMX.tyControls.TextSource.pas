unit FMX.tyControls.TextSource;

{ Text through FMX's TTextLayout on platforms without GDI. A run is drawn
  into a transparent, unscaled bitmap. Its alpha plane is the coverage the
  painter needs, independent of native pixel order and of the target colour.
  Registering the source needs no canvas until the first measurement. }

interface

implementation

uses
  System.Classes, System.SysUtils, System.Math, System.Math.Vectors, System.Types,
  System.UITypes, FMX.Graphics, FMX.TextLayout, tyControls.TextSource;

type
  TTyFmxTextSource = class(TTyTextSource)
  private
    FMetricFont: TTyTextFont;
    FMetric: TTyFontPixelMetric;
  public
    function TextSizeStyle(const AFont: TTyTextFont; const AText: string;
      ARightToLeft, AShowPrefix: Boolean): TSize; override;
    function TextExtent(const AFont: TTyTextFont; const AText: string): TSize; override;
    function FontPixelMetric(const AFont: TTyTextFont): TTyFontPixelMetric; override;
    function RenderRun(const AFont: TTyTextFont; AX, AY: Single; AAlign: TAlignment;
      const AText: string; ALight, ARightToLeft, AShowPrefix: Boolean;
      out ARun: TTyTextRun): Boolean; override;
    function RenderTurnedRun(const AFont: TTyTextFont; AX, AY: Single; AOrientation: Integer;
      AAlign: TAlignment; const AText: string; out ARun: TTyTextRun): Boolean; override;
    function SubpixelText: Boolean; override;
    procedure DropKept; override;
  end;

function NewLayout(const AFont: TTyTextFont; const AText: string;
  ARightToLeft, AShowPrefix: Boolean): TTextLayout;
begin
  Result := TTextLayoutManager.DefaultTextLayout.Create;
  try
    Result.BeginUpdate;
    try
      if (AFont.Name <> '') and not SameText(AFont.Name, 'default') then
        Result.Font.Family := AFont.Name;
      Result.Font.Size := AFont.Height;
      Result.Font.Style := AFont.Style;
      Result.Color := TAlphaColorRec.White;
      Result.RightToLeft := ARightToLeft;
      if AShowPrefix then Result.Text := TyRemoveTextPrefix(AText)
      else Result.Text := AText;
    finally
      Result.EndUpdate;
    end;
  except
    Result.Free;
    raise;
  end;
end;

function SizeOfLayout(ALayout: TTextLayout): TSize;
begin
  if ALayout.Text = '' then Exit(TSize.Create(0, 0));
  Result := TSize.Create(Ceil(ALayout.TextWidth), Ceil(ALayout.TextHeight));
end;

function TTyFmxTextSource.TextSizeStyle(const AFont: TTyTextFont; const AText: string;
  ARightToLeft, AShowPrefix: Boolean): TSize;
var
  layout: TTextLayout;
begin
  if AText = '' then Exit(TSize.Create(0, 0));
  layout := NewLayout(AFont, AText, ARightToLeft, AShowPrefix);
  try
    Result := SizeOfLayout(layout);
  finally
    layout.Free;
  end;
end;

function TTyFmxTextSource.TextExtent(const AFont: TTyTextFont; const AText: string): TSize;
begin
  Result := TextSizeStyle(AFont, AText, False, False);
end;

function Rasterize(ALayout: TTextLayout; APenX, APenY, AOrientation: Integer;
  var ARun: TTyTextRun): Boolean;
var
  bmp: TBitmap;
  data: TBitmapData;
  x, y, i, channels: Integer;
  coverage: Byte;
begin
  Result := False;
  bmp := TBitmap.Create(ARun.Width, ARun.Height);
  try
    bmp.Clear(0);
    if not bmp.Canvas.BeginScene then Exit;
    try
      { The layout may have a nonzero horizontal origin in RTL mode.
        Remove that offset before rotating around the pen. }
      ALayout.TopLeft := PointF(-ALayout.TextRect.Left, -ALayout.TextRect.Top);
      bmp.Canvas.SetMatrix(TMatrix.CreateRotation(-AOrientation * (Pi / 1800))
        * TMatrix.CreateTranslation(APenX, APenY));
      ALayout.RenderLayout(bmp.Canvas);
    finally
      bmp.Canvas.EndScene;
    end;
    if not bmp.Map(TMapAccess.Read, data) then Exit;
    try
      { Straight runs use the painter's linear blend with equal colour-channel
        coverage. Rotated runs use its single-channel mask blend. }
      if ARun.Kind = trkSubpixel then channels := 3 else channels := 1;
      SetLength(ARun.Cov, ARun.Width * ARun.Height * channels);
      i := 0;
      for y := 0 to ARun.Height - 1 do
        for x := 0 to ARun.Width - 1 do
        begin
          coverage := TAlphaColorRec(data.GetPixel(x, y)).A;
          ARun.Cov[i] := coverage;
          if channels = 3 then
          begin
            ARun.Cov[i + 1] := coverage;
            ARun.Cov[i + 2] := coverage;
          end;
          Inc(i, channels);
        end;
    finally
      bmp.Unmap(data);
    end;
    Result := True;
  finally
    bmp.Free;
  end;
end;

function TTyFmxTextSource.RenderRun(const AFont: TTyTextFont; AX, AY: Single;
  AAlign: TAlignment; const AText: string; ALight, ARightToLeft, AShowPrefix: Boolean;
  out ARun: TTyTextRun): Boolean;
var
  layout: TTextLayout;
  size: TSize;
  margin: Integer;
begin
  Result := False;
  ARun := Default(TTyTextRun);
  layout := NewLayout(AFont, AText, ARightToLeft, AShowPrefix);
  try
    size := SizeOfLayout(layout);
    if (size.cx <= 0) or (size.cy <= 0) then Exit;
    TyTextRunOrigin(AX, AY, AAlign, size.cx, ARun.Left, ARun.Top);
    margin := size.cy div 2 + 2;
    Dec(ARun.Left, margin);
    Dec(ARun.Top, margin);
    ARun.Width := size.cx + 2 * margin;
    ARun.Height := size.cy + 2 * margin;
    ARun.Kind := trkSubpixel;
    Result := Rasterize(layout, margin, margin, 0, ARun);
  finally
    layout.Free;
  end;
end;

function TTyFmxTextSource.RenderTurnedRun(const AFont: TTyTextFont; AX, AY: Single;
  AOrientation: Integer; AAlign: TAlignment; const AText: string; out ARun: TTyTextRun): Boolean;
var
  layout: TTextLayout;
  size: TSize;
  place: TTyTurnedRunPlace;
begin
  Result := False;
  ARun := Default(TTyTextRun);
  layout := NewLayout(AFont, AText, False, False);
  try
    size := SizeOfLayout(layout);
    if (size.cx <= 0) or (size.cy <= 0) then Exit;
    if not TyTurnedRunPlace(size, AX, AY, AOrientation, AAlign, place) then Exit;
    ARun.Left := place.X;
    ARun.Top := place.Y;
    ARun.Width := place.Width;
    ARun.Height := place.Height;
    ARun.Kind := trkMask;
    Result := Rasterize(layout, place.PenX, place.PenY, AOrientation, ARun);
  finally
    layout.Free;
  end;
end;

{ The same two samples as the GDI source. Read the visible vertical bounds
  so the baseline uses the same font and layout as the drawn caption. }
function VerticalBounds(const AFont: TTyTextFont; const AText: string;
  out ATop, ABottom, AHeight: Integer): Boolean;
var
  layout: TTextLayout;
  size: TSize;
  run: TTyTextRun;
  x, y: Integer;
begin
  Result := False;
  layout := NewLayout(AFont, AText, False, False);
  try
    size := SizeOfLayout(layout);
    if (size.cx <= 0) or (size.cy <= 0) then Exit;
    run.Kind := trkMask;
    run.Width := size.cx;
    run.Height := size.cy;
    if not Rasterize(layout, 0, 0, 0, run) then Exit;
    AHeight := size.cy;
    for y := 0 to size.cy - 1 do
      for x := 0 to size.cx - 1 do
        if run.Cov[y * size.cx + x] <> 0 then
        begin
          if not Result then ATop := y;
          ABottom := y + 1;
          Result := True;
          Break;
        end;
  finally
    layout.Free;
  end;
end;

function TTyFmxTextSource.FontPixelMetric(const AFont: TTyTextFont): TTyFontPixelMetric;
var
  font: TTyTextFont;
begin
  font := AFont;
  font.Style := font.Style * [TFontStyle.fsBold, TFontStyle.fsItalic];
  if FMetric.Defined and (FMetricFont.Height = font.Height)
    and (FMetricFont.Name = font.Name) and (FMetricFont.Style = font.Style) then Exit(FMetric);
  Result := Default(TTyFontPixelMetric);
  Result.Defined := VerticalBounds(font, 'acemu', Result.xLine, Result.Baseline, Result.Lineheight)
    and VerticalBounds(font, 'gDjSO', Result.CapLine, Result.DescentLine, Result.Lineheight);
  FMetricFont := font;
  FMetric := Result;
end;

function TTyFmxTextSource.SubpixelText: Boolean;
begin
  Result := False;
end;

procedure TTyFmxTextSource.DropKept;
begin
  FMetric.Defined := False;
  FMetricFont.Name := '';
end;

var
  Source: TTyFmxTextSource;

initialization
  { Linking this unit explicitly alongside the Windows package should leave
    the GDI source in place. }
  if TyTextSource = nil then
  begin
    Source := TTyFmxTextSource.Create;
    TyRegisterTextSource(Source);
  end;

finalization
  TyUnregisterTextSource(Source);
  Source.Free;

end.
