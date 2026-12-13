{ Keep the same browsing and editing actions on both native forms. }
function EntryTitle(const Entry: TGalleryEntry; Chinese: Boolean): string;
begin
  if Chinese and (Entry.TitleCN <> '') then Result := Entry.TitleCN
  else Result := Entry.Title;
  if not Entry.Ok then Result := '×  ' + Result;
end;

{$IFDEF GALLERY_MANUAL_BOUNDS}
{ FMX 10.4 routes window size changes through SetBounds and has no Constraints. }
procedure TGallery.SetBounds(ALeft, ATop, AWidth, AHeight: Integer);
begin
  if AWidth < GalleryMinWidth then AWidth := GalleryMinWidth;
  if AHeight < GalleryMinHeight then AHeight := GalleryMinHeight;
  inherited SetBounds(ALeft, ATop, AWidth, AHeight);
end;
{$ENDIF}

procedure TGallery.CreateWidgets;
  function NewLabel(Title: Boolean = False): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := Self;
    {$IFDEF GALLERY_FMX}
    Result.StyledSettings := [];
    Result.TextSettings.Font.Family := 'Segoe UI';
    Result.TextSettings.Font.Size := 14;
    Result.TextSettings.FontColor := $FF294056;
    Result.WordWrap := False;
    if Title then
    begin
      Result.TextSettings.Font.Size := 21;
      Result.TextSettings.FontColor := $FF116E70;
    end;
    {$ELSE}
    Result.AutoSize := False;
    Result.Layout := Vcl.StdCtrls.tlCenter;
    Result.ShowAccelChar := False;
    Result.EllipsisPosition := epEndEllipsis;
    Result.Font.Color := $00564029;
    if Title then
    begin
      Result.Font.Size := 15;
      Result.Font.Color := $00706E11;
    end;
    {$ENDIF}
    Result.Font.Style := [TFontStyle.fsBold];
  end;
  function NewCombo: TComboBox;
  begin
    Result := TComboBox.Create(Self);
    Result.Parent := Self;
    {$IFNDEF GALLERY_FMX}Result.Style := csDropDownList;{$ENDIF}
    Result.DropDownCount := 16;
  end;
  function NewButton(Action: TNotifyEvent): TButton;
  begin
    Result := TButton.Create(Self);
    Result.Parent := Self;
    Result.OnClick := Action;
  end;
begin
  {$IFNDEF GALLERY_MANUAL_BOUNDS}
  Constraints.MinWidth := GalleryMinWidth;
  Constraints.MinHeight := GalleryMinHeight;
  {$ENDIF}
  Heading := NewLabel(True);
  ThemeLabel := NewLabel;
  CountLabel := NewLabel;
  EditorLabel := NewLabel;
  TitleLabel := NewLabel;
  NotesLabel := NewLabel;
  Themes := NewCombo;
  Themes.OnChange := ThemeChanged;
  Mode := NewButton(SwitchMode);
  LanguageBtn := NewButton(ChangeLanguage);
  Category := NewCombo;
  Category.OnChange := ChangeCategory;
  Examples := TListBox.Create(Self);
  Examples.Parent := Self;
  OptionEdit := TMemo.Create(Self);
  OptionEdit.Parent := Self;
  OptionEdit.WordWrap := False;
  Status := TMemo.Create(Self);
  Status.Parent := Self;
  Status.ReadOnly := True;
  Status.WordWrap := True;
  {$IFDEF GALLERY_FMX}
  Examples.OnChange := SelectExample;
  Examples.ItemHeight := 28;
  OptionEdit.StyledSettings := OptionEdit.StyledSettings - [TStyledSetting.Family, TStyledSetting.Size];
  OptionEdit.TextSettings.Font.Family := 'Consolas';
  OptionEdit.TextSettings.Font.Size := 14;
  OptionEdit.OnChangeTracking := EditorChanged;
  {$ELSE}
  Examples.OnClick := SelectExample;
  Examples.IntegralHeight := False;
  Examples.ScrollWidth := 360;
  OptionEdit.Font.Name := 'Consolas';
  OptionEdit.Font.Size := 10;
  OptionEdit.ScrollBars := ssBoth;
  OptionEdit.WantTabs := True;
  OptionEdit.OnChange := EditorChanged;
  Status.ScrollBars := ssVertical;
  {$ENDIF}
  ApplyBtn := NewButton(ApplyChanges);
  FormatBtn := NewButton(FormatOption);
  NextBtn := NewButton(Advance);
  ExportBtn := NewButton(SavePng);
  Chart := TTyAdvanceChart.Create(Self);
  Chart.Parent := Self;
  Chart.OnResolveImage := ChartResolveImage;
  SeqTimer := TTimer.Create(Self);
  SeqTimer.Enabled := False;
  SeqTimer.OnTimer := Advance;
end;

procedure TGallery.LayoutWidgets(Sender: TObject);
var
  W, H, ListW, CodeW, CodeX, ChartX, ChartW, ChartBottom: Integer;
  ScaleFactor: Double;
  procedure Place(Item: TControl; X, Y, Width, Height: Integer);
  begin
    Item.SetBounds(Round(X * ScaleFactor), Round(Y * ScaleFactor),
      Round(Width * ScaleFactor), Round(Height * ScaleFactor));
  end;
begin
  if (Chart = nil) or (csDestroying in ComponentState) then Exit;
  ScaleFactor := {$IFDEF GALLERY_FMX}1{$ELSE}CurrentPPI / 96{$ENDIF};
  W := Round(ClientWidth / ScaleFactor);
  H := Round(ClientHeight / ScaleFactor);
  if (W < 600) or (H < 300) then Exit;
  ListW := W div 5;
  if ListW > 320 then ListW := 320;
  CodeW := W * 27 div 100;
  if CodeW > 490 then CodeW := 490;
  CodeX := ListW + 32;
  ChartX := CodeX + CodeW + 16;
  ChartW := W - ChartX - 16;
  ChartBottom := H - 144;
  Place(Heading, 16, 9, W - 472, 36);
  Place(ThemeLabel, W - 447, 13, 64, 27);
  Place(Themes, W - 382, 13, 154, 28);
  Place(Mode, W - 220, 12, 102, 30);
  Place(LanguageBtn, W - 110, 12, 94, 30);
  Place(CountLabel, 16, 60, ListW, 28);
  Place(Category, 16, 96, ListW, 30);
  Place(Examples, 16, 134, ListW, H - 150);
  Place(EditorLabel, CodeX, 60, CodeW, 28);
  Place(OptionEdit, CodeX, 96, CodeW, H - 154);
  Place(ApplyBtn, CodeX, H - 48, (CodeW - 8) div 2, 32);
  Place(FormatBtn, CodeX + (CodeW + 8) div 2, H - 48, (CodeW - 8) div 2, 32);
  Place(TitleLabel, ChartX, 58, ChartW - 120, 32);
  Place(ExportBtn, W - 126, 57, 110, 32);
  Place(Chart, ChartX, 96, ChartW, ChartBottom - 96);
  Place(NotesLabel, ChartX, ChartBottom + 6, ChartW - 140, 32);
  Place(NextBtn, W - 150, ChartBottom + 6, 134, 30);
  Place(Status, ChartX, ChartBottom + 44, ChartW, 84);
end;

procedure TGallery.UpdateLabels;
var
  Count, Steps: Integer;
  function L(const English, CN: string): string;
  begin
    if Chinese then Result := CN else Result := English;
  end;
begin
  LabelText(Heading, 'TyAdvanceChart   /   ' + L('Gallery', '示例图库') +
    {$IFDEF GALLERY_FMX}'   ·   FMX'{$ELSE}'   ·   VCL'{$ENDIF});
  LabelText(ThemeLabel, L('Theme', '主题'));
  ButtonText(LanguageBtn, L('中文', 'English'));
  if TyDefaultController.Mode = 'dark' then ButtonText(Mode, L('Light chart', '亮色图表'))
  else ButtonText(Mode, L('Dark chart', '暗色图表'));
  ButtonText(ApplyBtn, L('Apply', '应用配置'));
  ButtonText(FormatBtn, L('Format JSON', '格式化 JSON'));
  ButtonText(ExportBtn, L('Save PNG', '保存 PNG'));
  LabelText(NotesLabel, L('Notes', '诊断信息'));
  if Slot < 0 then Exit;
  Count := Length(VisibleSlots);
  LabelText(CountLabel, Format(L('Examples  ·  %d / %d', '示例  ·  %d / %d'), [Count, Length(Entries)]));
  LabelText(EditorLabel, 'Option  /  ' + Entries[Slot].Id);
  LabelText(TitleLabel, EntryTitle(Entries[Slot], Chinese));
  Steps := Length(Entries[Slot].StepFiles);
  NextBtn.Visible := Steps > 1;
  NextBtn.Enabled := (Steps > 1) and ((Step < Steps-1) or (Entries[Slot].LoopTo >= 0));
  ButtonText(NextBtn, Format(L('Next  ·  %d / %d', '下一步  ·  %d / %d'), [Step+1, Steps]));
end;
