program tyadvchart_fmx_text;

{ Exercise the portable FMX source explicitly, even on Windows where the
  framework package normally registers GDI. }

{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.Types, System.Classes, FMX.Forms,
  tyControls.TextSource, FMX.tyControls.TextSource;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then raise Exception.Create(AMessage);
end;

function InkBounds(const ARun: TTyTextRun): TRect;
var
  channels, x, y: Integer;
begin
  Result := Rect(MaxInt, MaxInt, -MaxInt, -MaxInt);
  if ARun.Kind = trkMask then channels := 1 else channels := 3;
  Check(Length(ARun.Cov) = ARun.Width * ARun.Height * channels, 'Coverage length');
  for y := 0 to ARun.Height - 1 do
    for x := 0 to ARun.Width - 1 do
      if ARun.Cov[(y * ARun.Width + x) * channels] > 0 then
      begin
        if x < Result.Left then Result.Left := x;
        if y < Result.Top then Result.Top := y;
        if x >= Result.Right then Result.Right := x + 1;
        if y >= Result.Bottom then Result.Bottom := y + 1;
      end;
  Check(Result.Right > Result.Left, 'No glyphs on the surface');
  Result.Offset(ARun.Left, ARun.Top);
end;

procedure CheckSource;
var
  font: TTyTextFont;
  source: TTyTextSource;
  size, prefix: TSize;
  metrics: TTyFontPixelMetric;
  run: TTyTextRun;
  r, rtl: TRect;
begin
  source := TyTextSource;
  Check(source <> nil, 'FMX text source missing');
  Check(not TyTextBySubpixels, 'Expected greyscale coverage');
  font := TyTextFont('default', 24, []);
  Check(TyTextExtent(font, '').cx = 0, 'Empty extent');
  size := TyTextSize(font, 'Sample');
  Check((size.cx > 24) and (size.cy >= 18), 'Unmeasured caption');
  prefix := source.TextSizeStyle(font, 'S&ample', False, True);
  Check((size.cx = prefix.cx) and (size.cy = prefix.cy), 'Prefix counted as ink');
  metrics := TyFontPixelMetric(font);
  Check(metrics.Defined and (metrics.CapLine < metrics.Baseline)
    and (metrics.xLine < metrics.Baseline) and (metrics.Baseline <= metrics.DescentLine)
    and (metrics.DescentLine <= metrics.Lineheight), 'Invalid font metrics');
  Check(source.RenderRun(font, 150, 10, taRightJustify, 'Sample', False, False,
    False, run), 'Straight run missing');
  Check(run.Kind = trkSubpixel, 'Straight run format');
  r := InkBounds(run);
  Check((r.Left >= 150 - size.cx - 2) and (r.Right > 140) and (r.Right <= 152)
    and (r.Top >= 9) and (r.Bottom <= 12 + size.cy), 'Straight run misplaced');
  Check(source.RenderRun(font, 12, 7, taLeftJustify, 'שלום', True, True, False, run),
    'RTL run missing');
  rtl := InkBounds(run);
  Check((rtl.Left >= 10) and (rtl.Left < 22), 'RTL run misplaced');
  Check(source.RenderTurnedRun(font, 60, 120, 900, taLeftJustify, 'Sample', run),
    'Turned run missing');
  Check(run.Kind = trkMask, 'Turned run format');
  r := InkBounds(run);
  Check((r.Top < 100) and (r.Bottom <= 122) and (r.Left >= 59)
    and (r.Height > r.Width), 'Rotation or pen origin');
  TyTextDropKept;
  Check(TyFontPixelMetric(font).Defined, 'Metric missing after cache invalidation');
end;

begin
  try
    Application.Initialize;
    CheckSource;
    Writeln('FMX TEXT OK');
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ' ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
