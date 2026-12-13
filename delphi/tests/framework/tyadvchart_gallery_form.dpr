program tyadvchart_gallery_form;
{$APPTYPE CONSOLE}
{$IFDEF TY_FMX}{$DEFINE GALLERY_FMX}{$ENDIF}
{$I ..\..\..\examples\delphi\shared\Gallery.inc}

procedure Check(Ok: Boolean; const Msg: string);
begin
  if not Ok then raise Exception.Create(Msg);
end;

procedure CheckEntries;
var
  Form: TGallery;
  I: Integer;
begin
  Form := TGallery.Create(nil);
  try
    for I := 3 to ParamCount do
    begin
      WriteLn('opening ', ParamStr(I));
      Flush(Output);
      Check(Form.SelectById(ParamStr(I)), 'Unknown example');
      Check(Form.ExportBtn.Enabled, Form.Status.Text);
      Form.Chart.RenderToBitmap.Free;
      WriteLn('rendered ', ParamStr(I));
    end;
  finally
    Form.Free;
  end;
end;

procedure Run;
var
  Form: TGallery;
  FileName, Original: string;
  Img: TTyBitmap;
  Formatter: TTyChartFormatter;
  Params: TTyChartParams;
  K, InitialWidth, InitialHeight: Integer;
  procedure ShowExample(const ID: string);
  begin
    Check(Form.SelectById(ID), 'Cannot select ' + ID);
    Check(Form.Chart.OptionError = '', ID + ': ' + Form.Chart.OptionError);
    Check(Form.ExportBtn.Enabled, ID + ': ' + Form.Status.Text);
    Check(Form.Entries[Form.Slot].Id = ID, 'Wrong entry ' + ID);
    Check(Form.Category.Items[Form.Category.ItemIndex] = Form.Entries[Form.Slot].Category,
      'Category mismatch');
  end;
begin
  Form := TGallery.Create(nil);
  try
    InitialWidth := Form.Width;
    InitialHeight := Form.Height;
    Form.SetBounds(Form.Left, Form.Top, 800, 400);
    Check((Form.Width >= 944) and (Form.Height >= 510), 'Minimum gallery window size');
    Form.SetBounds(Form.Left, Form.Top, InitialWidth, InitialHeight);
    Check(Length(Form.Entries) = 273, 'Index should group frames');
    Check(Form.Category.Items.Count = 25, 'Categories');
    Check(Form.Examples.Items.Count < 273, 'Filter examples by category');
    Check(TyChartFindFormatter('bar-polar-real-estate.formatter', Formatter), 'Missing callback');
    SetLength(Params, 1);
    Params[0] := TyChartBlankParams;
    Params[0].DataIndex := 0;
    Check(Formatter(Params) = '北京<br>Lowest：5000<br>Highest：10000<br>Average：6785.71', 'Callback locale');
    ShowExample('pie-simple');
    Check(Pos('pie', Form.OptionEdit.Text) > 0, 'Option editor not populated');
    Check(Form.OptionEdit.Lines.Count > 1, 'Editor should display separate JSON lines');
    Form.OptionEdit.Text := '{"title":{"text":"新图表"},"series":[]}';
    Form.ChangeLanguage(nil);
    Check(Pos('新图表', Form.OptionEdit.Text) > 0, 'Language switch replaced edit');
    Check(Form.Examples.Items[Form.Examples.ItemIndex] = Form.Entries[Form.Slot].TitleCN, 'Chinese title');
    Form.FormatBtn.OnClick(Form.FormatBtn);
    Check(Form.OptionEdit.Lines.Count > 1, 'Format button should display multiple lines');
    Form.ApplyBtn.OnClick(Form.ApplyBtn);
    Check(Pos('新图表', Form.Chart.GetOptionJson) > 0, 'Apply Unicode option');
    Form.OptionEdit.Text := '{"title":';
    Form.ApplyBtn.OnClick(Form.ApplyBtn);
    Check((Form.Status.Text <> '') and not Form.ExportBtn.Enabled, 'Invalid option');
    Form.OptionEdit.Text := '{"xAxis":{"axisLabl":{}},"yAxis":{}}';
    Form.ApplyBtn.OnClick(Form.ApplyBtn);
    Check(Pos('axisLabl', Form.Status.Text) > 0, 'Unknown option diagnostics');
    ShowExample('bar-race');
    Check(Form.SeqTimer.Enabled, 'Timer not started');
    Original := Form.OptionEdit.Text;
    Form.NextBtn.OnClick(Form.NextBtn);
    Check((Form.Step = 1) and (Form.OptionEdit.Text <> Original), 'Next step');
    Check(Pos('"bar"', Form.Chart.GetOptionJson) > 0, 'Step replaced the series');
    Form.SeqTimer.OnTimer(Form.SeqTimer);
    Check(Form.Step = 2, 'Timer');
    Form.OptionEdit.Text := '{"series":[]}';
    Check(not Form.SeqTimer.Enabled, 'Typing must pause playback before Apply');
    Form.ApplyBtn.OnClick(Form.ApplyBtn);
    Check(not Form.SeqTimer.Enabled, 'Timer must not overwrite edits');
    ShowExample('pie-parliament-transition');
    Form.NextStep;
    Form.NextStep;
    Check(Form.Step = 0, 'Loop to start');
    ShowExample('map-bar-morph');
    Form.NextStep;
    Check((Form.Step = 1) and (Form.Chart.OptionError = ''), 'Step with notMerge settings');
    ShowExample('map-usa-projection');
    Form.Chart.RenderToBitmap.Free;
    ShowExample('custom-ohlc');
    Form.Chart.RenderToBitmap.Free;
    ShowExample('bar-rich-text');
    Img := nil;
    Form.ChartResolveImage(nil, '__ROOT__/data/asset/img/weather/sunny_128.png', Img);
    try
      Check((Img <> nil) and (Img.Width > 0), 'Bundled image');
    finally
      Img.Free;
    end;
    Check(Form.SelectById('scatter-nebula'), 'Unavailable example should be listed');
    Check(not Form.ExportBtn.Enabled and (Pos('57.2', Form.Status.Text) > 0), 'Unavailable reason');
    ShowExample('line-simple');
    Check(not ExportRequested, 'Unexpected batch mode');
    Check(not Form.SeqTimer.Enabled and Form.ExportBtn.Enabled, 'Reset state');
    K := Form.Themes.Items.IndexOf('office');
    Check(K >= 0, 'No office theme');
    Form.Themes.ItemIndex := K;
    Form.ThemeChanged(nil);
    Check(Form.Chart.ActiveController.ThemeName = 'office', 'Theme selection');
    Form.Mode.OnClick(Form.Mode);
    Check(Form.Chart.ActiveController.Mode = 'dark', 'Dark theme');
    FileName := TPath.Combine(TPath.GetTempPath, TPath.GetRandomFileName + '.png');
    try
      Form.ExportChart(FileName);
      Img := TTyBitmap.Create(FileName);
      try
        Check((Img.Width > 100) and (Img.Height > 100), 'Invalid PNG');
      finally
        Img.Free;
      end;
    finally
      if FileExists(FileName) then DeleteFile(FileName);
    end;
    WriteLn(Length(Form.Entries), ' entries, GALLERY FORM OK');
  finally
    Form.Free;
  end;
end;

begin
  try
    Application.Initialize;
    if ParamStr(2) = '--entries' then CheckEntries else Run;
  except
    on E: Exception do
    begin
      WriteLn(E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
