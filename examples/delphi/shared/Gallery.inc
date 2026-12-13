uses
  System.Classes, System.SysUtils, System.IOUtils, System.Types, System.UITypes,
  {$IFDEF GALLERY_FMX}
  FMX.Forms, FMX.Types, FMX.Controls, FMX.StdCtrls, FMX.ListBox, FMX.Layouts,
  FMX.Dialogs, FMX.Memo, FMX.Graphics, FMX.tyControls.AdvanceChart, FMX.tyControls.Controller,
  {$ELSE}
  Vcl.Forms, Vcl.Controls, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Graphics, Vcl.Dialogs,
  Vcl.tyControls.AdvanceChart, Vcl.tyControls.Controller,
  {$ENDIF}
  tyControls.BuiltinThemes, tyControls.Bitmap, tyControls.AdvanceChart.Diagnose,
  tyControls.AdvanceChart.Handlers,
  fpjson, ugalleryindex, ugenerated, ucallbacks, urenderitems, ualbersusa, GallerySupport;

const
  GalleryMinWidth = 944;
  GalleryMinHeight = 510;

{$IF Defined(GALLERY_FMX) and (CompilerVersion < 35.0)}
  {$DEFINE GALLERY_MANUAL_BOUNDS}
{$IFEND}

type
  TGallery = class(TForm)
  private
    Chart: TTyAdvanceChart;
    Category, Themes: TComboBox;
    Examples: TListBox;
    OptionEdit, Status: TMemo;
    Mode, NextBtn, ApplyBtn, ExportBtn, FormatBtn, LanguageBtn: TButton;
    Heading, ThemeLabel, CountLabel, EditorLabel, TitleLabel, NotesLabel: TLabel;
    SeqTimer: TTimer;
    Entries: TGalleryEntries;
    VisibleSlots: TArray<Integer>;
    Slot, Step: Integer;
    Updating, Chinese, Shortened: Boolean;
    Folder, Maps, Images, Original, Displayed: string;
    procedure CreateWidgets;
    procedure LayoutWidgets(Sender: TObject);
    procedure UpdateLabels;
    procedure ChangeLanguage(Sender: TObject);
    procedure ThemeChanged(Sender: TObject);
    procedure SwitchMode(Sender: TObject);
    procedure ChangeCategory(Sender: TObject);
    procedure FillList(Target: Integer);
    procedure SelectExample(Sender: TObject);
    procedure LoadStep(Index: Integer; Merge: Boolean);
    procedure SetEditorText(const S: string);
    function EditorText: string;
    procedure EditorChanged(Sender: TObject);
    procedure ApplyChanges(Sender: TObject);
    procedure FormatOption(Sender: TObject);
    procedure ApplyText(const Text: string; Merge: Boolean);
    procedure ShowProblem(const Msg: string);
    procedure SetNotice(const Msg: string);
    procedure NextStep;
    procedure Advance(Sender: TObject);
    procedure ChartResolveImage(Sender: TObject; const AUrl: string; var AImage: TTyBitmap);
    procedure SavePng(Sender: TObject);
    procedure ExportChart(const FileName: string);
  public
    constructor Create(AOwner: TComponent); override;
    {$IFDEF GALLERY_MANUAL_BOUNDS}
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: Integer); overload; override;
    {$ENDIF}
    function SelectById(const Id: string): Boolean;
  end;

procedure LabelText(C: TLabel; const S: string);
begin
  C.{$IFDEF GALLERY_FMX}Text{$ELSE}Caption{$ENDIF} := S;
end;

procedure ButtonText(C: TButton; const S: string);
begin
  C.{$IFDEF GALLERY_FMX}Text{$ELSE}Caption{$ENDIF} := S;
end;

constructor TGallery.Create(AOwner: TComponent);
var
  Dir, Name: string;
  I: Integer;
  Entry: TGalleryEntry;
  Categories: TStringList;
begin
  inherited CreateNew(AOwner);
  Updating := True;
  Slot := -1;
  Caption := 'TyAdvanceChart';
  {$IFDEF GALLERY_FMX}
  Position := TFormPosition.ScreenCenter;
  Fill.Kind := TBrushKind.Solid;
  Fill.Color := $FFF3F6F9;
  {$ELSE}
  Position := poScreenCenter;
  Font.Name := 'Segoe UI';
  Font.Size := 10;
  Color := $00F9F6F3;
  {$ENDIF}
  ClientWidth := 1240;
  ClientHeight := 740;
  Folder := FindGallery;
  Dir := ExtractFilePath(ExcludeTrailingPathDelimiter(Folder));
  Maps := Dir + 'maps' + PathDelim;
  Images := Dir + 'images' + PathDelim;
  GalleryDataDir := Dir + 'data' + PathDelim;
  Entries := LoadGalleryIndex(Folder + 'index.json');
  if Length(Entries) = 0 then raise Exception.Create('Empty gallery index in ' + Folder);
  RegisterGalleryRenderItems;
  RegisterGalleryCallbacks;
  RegisterAlbersUsa;
  TyRegisterBuiltinThemes;
  TyDefaultController.ThemeName := 'default';
  TyDefaultController.Mode := 'light';
  CreateWidgets;
  Categories := TStringList.Create;
  try
    Categories.Sorted := True;
    Categories.Duplicates := dupIgnore;
    for Entry in Entries do Categories.Add(Entry.Category);
    Category.Items.Assign(Categories);
  finally
    Categories.Free;
  end;
  for Name in TyBuiltinThemeNames do Themes.Items.Add(Name);
  Themes.ItemIndex := Themes.Items.IndexOf('default');
  OnResize := LayoutWidgets;
  LayoutWidgets(nil);
  Updating := False;
  UpdateLabels;
  for I := 1 to ParamCount do
    if ParamStr(I) = '--example' then
    begin
      if not SelectById(ParamStr(I+1)) then
      begin
        FillList(0);
        ShowProblem('Unknown example: ' + ParamStr(I+1));
      end;
      Exit;
    end;
  if not SelectById('bar-simple') then FillList(0);
end;

{$I GalleryWidgets.inc}

procedure TGallery.ThemeChanged(Sender: TObject);
begin
  if not Updating and (Themes.ItemIndex >= 0) then
    TyDefaultController.ThemeName := Themes.Items[Themes.ItemIndex];
end;

procedure TGallery.SwitchMode(Sender: TObject);
begin
  if TyDefaultController.Mode = 'dark' then TyDefaultController.Mode := 'light'
  else TyDefaultController.Mode := 'dark';
  UpdateLabels;
end;

procedure TGallery.ChangeLanguage(Sender: TObject);
var I, Old: Integer;
begin
  Chinese := not Chinese;
  Updating := True;
  Old := Examples.ItemIndex;
  try
    Examples.Items.BeginUpdate;
    try
      for I := 0 to High(VisibleSlots) do
        Examples.Items[I] := EntryTitle(Entries[VisibleSlots[I]], Chinese);
    finally
      Examples.Items.EndUpdate;
    end;
    Examples.ItemIndex := Old;
    {$IFDEF GALLERY_FMX}
    if Old >= 0 then Examples.ScrollToItem(Examples.ItemByIndex(Old));
    {$ENDIF}
  finally
    Updating := False;
  end;
  UpdateLabels;
end;

procedure TGallery.ChangeCategory(Sender: TObject);
begin
  if not Updating and (Category.ItemIndex >= 0) then FillList(-1);
end;

procedure TGallery.FillList(Target: Integer);
var
  I, Count, Row: Integer;
begin
  Updating := True;
  try
    if Target >= 0 then Category.ItemIndex := Category.Items.IndexOf(Entries[Target].Category);
    Count := 0;
    Row := 0;
    SetLength(VisibleSlots, Length(Entries));
    Examples.Items.BeginUpdate;
    try
      Examples.Items.Clear;
      for I := 0 to High(Entries) do
        if Entries[I].Category = Category.Items[Category.ItemIndex] then
        begin
          if I = Target then Row := Count;
          VisibleSlots[Count] := I;
          Examples.Items.Add(EntryTitle(Entries[I], Chinese));
          Inc(Count);
        end;
    finally
      Examples.Items.EndUpdate;
    end;
    SetLength(VisibleSlots, Count);
    if Count > 0 then
    begin
      Examples.ItemIndex := Row;
      {$IFDEF GALLERY_FMX}Examples.ScrollToItem(Examples.ItemByIndex(Row));{$ENDIF}
    end;
  finally
    Updating := False;
  end;
  SelectExample(nil);
end;

function TGallery.SelectById(const Id: string): Boolean;
var I: Integer;
begin
  for I := 0 to High(Entries) do
    if Entries[I].Id = Id then
    begin
      FillList(I);
      Exit(True);
    end;
  Result := False;
end;

procedure TGallery.SelectExample(Sender: TObject);
begin
  if Updating or (Examples.ItemIndex < 0) or (Examples.ItemIndex >= Length(VisibleSlots)) then Exit;
  if (Sender <> nil) and (Slot = VisibleSlots[Examples.ItemIndex]) then Exit;
  SeqTimer.Enabled := False;
  Slot := VisibleSlots[Examples.ItemIndex];
  Step := 0;
  Caption := 'TyAdvanceChart  /  ' + Entries[Slot].Id;
  UpdateLabels;
  if not Entries[Slot].Ok then
  begin
    Chart.Option := '';
    SetEditorText('');
    ShowProblem(Entries[Slot].Reason);
    SetNotice('Example unavailable' + sLineBreak + 'See the notes below.');
    Exit;
  end;
  LoadStep(0, False);
  if NextBtn.Enabled and ExportBtn.Enabled and (Entries[Slot].Interval > 0) then
  begin
    SeqTimer.Interval := Entries[Slot].Interval;
    SeqTimer.Enabled := True;
  end;
end;

procedure TGallery.SetEditorText(const S: string);
var Preview: string;
begin
  Original := S;
  Shortened := Length(S) > 256 * 1024;
  if Shortened then Preview := Copy(S, 1, 64 * 1024) + sLineBreak + '...'
  else Preview := S;
  {$IFNDEF GALLERY_FMX}
  { The Windows multiline edit control requires CRLF even for LF-only assets. }
  Preview := AdjustLineBreaks(Preview);
  {$ENDIF}
  Updating := True;
  try
    OptionEdit.Text := Preview;
    Displayed := OptionEdit.Text;
    OptionEdit.SelStart := 0;
  finally
    Updating := False;
  end;
end;

function TGallery.EditorText: string;
begin
  Result := OptionEdit.Text;
  if Result = Displayed then Result := Original;
end;

procedure TGallery.EditorChanged(Sender: TObject);
begin
  if not Updating then SeqTimer.Enabled := False;
end;

procedure TGallery.ApplyChanges(Sender: TObject);
begin
  SeqTimer.Enabled := False;
  ApplyText(EditorText, False);
end;

procedure TGallery.FormatOption(Sender: TObject);
var S: string;
begin
  SeqTimer.Enabled := False;
  if TyOptFormat(EditorText, S) then SetEditorText(S)
  else ApplyChanges(nil);
end;

procedure TGallery.ShowProblem(const Msg: string);
begin
  SeqTimer.Enabled := False;
  ExportBtn.Enabled := False;
  Status.Text := Msg;
end;

procedure TGallery.SetNotice(const Msg: string);
var Config: TJSONObject;
begin
  if Msg = '' then Chart.HideLoading
  else
  begin
    Config := TJSONObject.Create(['text', Msg, 'showSpinner', False, 'fontSize', 13]);
    try
      Chart.ShowLoading(Config.AsJSON);
    finally
      Config.Free;
    end;
  end;
end;

procedure TGallery.ApplyText(const Text: string; Merge: Boolean);
var
  Opt, Options, NotesText, Notice: string;
begin
  try
    SetNotice('');
    Opt := PrepareOption(Entries[Slot], Text, Maps);
    if Merge then
    begin
      Options := Entries[Slot].StepOpts[Step];
      if Options <> '' then Chart.SetOption(Opt, Options)
      else Chart.SetOption(Opt, False);
    end else Chart.SetOption(Opt, True);
    if Chart.OptionError <> '' then
    begin
      ShowProblem(Chart.OptionError);
      Exit;
    end;
    { Subsequent steps are fragments. Diagnose the merged chart, while the
      editor preserves the actual setOption payload of the current step. }
    if Merge then NotesText := Chart.GetOptionJson else NotesText := Text;
    Status.Text := GalleryNotes(Entries[Slot], NotesText, Maps, Images,
      Shortened and (Text = Original), Notice);
    SetNotice(Notice);
    ExportBtn.Enabled := True;
  except
    on E: Exception do ShowProblem(E.Message);
  end;
end;

procedure TGallery.LoadStep(Index: Integer; Merge: Boolean);
var Name, Text: string;
begin
  Step := Index;
  UpdateLabels;
  if Length(Entries[Slot].StepFiles) > 0 then Name := Entries[Slot].StepFiles[Index]
  else Name := Entries[Slot].FileName;
  try
    Text := ReadGalleryOption(Folder, Name);
    SetEditorText(Text);
    ApplyText(Text, Merge);
  except
    on E: Exception do
    begin
      Chart.Option := '';
      SetEditorText('');
      ShowProblem(E.Message);
    end;
  end;
end;

procedure TGallery.NextStep;
var Index: Integer;
begin
  if (Slot < 0) or not NextBtn.Enabled then Exit;
  Index := Step + 1;
  if Index > High(Entries[Slot].StepFiles) then Index := Entries[Slot].LoopTo;
  if (Index < 0) or (Index > High(Entries[Slot].StepFiles)) then
    SeqTimer.Enabled := False
  else LoadStep(Index, True);
end;

procedure TGallery.Advance(Sender: TObject);
var Playing: Boolean;
begin
  Playing := SeqTimer.Enabled;
  SeqTimer.Enabled := False;
  NextStep;
  SeqTimer.Enabled := Playing and NextBtn.Enabled and ExportBtn.Enabled;
end;

procedure TGallery.ChartResolveImage(Sender: TObject; const AUrl: string; var AImage: TTyBitmap);
var Path: string;
begin
  Path := GalleryImageFile(Images, AUrl);
  if (Path = '') or not FileExists(Path) then Exit;
  try
    AImage := TTyBitmap.Create(Path);
  except
    on E: Exception do Status.Text := E.Message;
  end;
end;

procedure TGallery.ExportChart(const FileName: string);
begin
  Chart.SaveToPng(FileName);
  Status.Text := 'PNG  ·  ' + FileName;
end;

procedure TGallery.SavePng(Sender: TObject);
var Dialog: TSaveDialog;
begin
  Dialog := TSaveDialog.Create(Self);
  try
    Dialog.Filter := 'PNG (*.png)|*.png';
    Dialog.DefaultExt := 'png';
    Dialog.FileName := Entries[Slot].Id + '.png';
    Dialog.Options := Dialog.Options + [TOpenOption.ofOverwritePrompt];
    if Dialog.Execute then
    try
      ExportChart(Dialog.FileName);
    except
      on E: Exception do Status.Text := E.Message;
    end;
  finally
    Dialog.Free;
  end;
end;

{ FMX creates its main form inside Application.Run. Batch mode creates its
  own unshown form so both applications can export before the event loop. }
function ExportRequested: Boolean;
var
  I, ThemeIndex: Integer;
  Form: TGallery;
begin
  Result := False;
  for I := 1 to ParamCount do
    if ParamStr(I) = '--shot' then
    begin
      Result := True;
      ExitCode := 1;
      if ParamStr(I+1) = '' then Exit;
      try
        Form := TGallery.Create(nil);
        try
          Form.SeqTimer.Enabled := False;
          if not Form.ExportBtn.Enabled then Exit;
          Form.Chart.AnimationMode := camOff;
          if (I+2 <= ParamCount) and (ParamStr(I+2) <> '--example') then
          begin
            ThemeIndex := Form.Themes.Items.IndexOf(ParamStr(I+2));
            if ThemeIndex < 0 then Exit;
            Form.Themes.ItemIndex := ThemeIndex;
            Form.ThemeChanged(nil);
            if ParamStr(I+3) = 'dark' then TyDefaultController.Mode := 'dark';
          end;
          Form.ExportChart(ParamStr(I+1));
          ExitCode := 0;
        finally
          Form.Free;
        end;
      except
        on E: Exception do ExitCode := 1;
      end;
      Exit;
    end;
end;
