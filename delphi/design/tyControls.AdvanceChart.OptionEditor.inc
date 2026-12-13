{ The Delphi IDE hosts both designers in VCL. Keep the form local to each
  registration unit so the packages can be installed independently or together. }
type
  TTyChartOptionDialog = class(TForm)
  private
    FOriginal: string;
    FEdit: TMemo;
    FIssues: TListBox;
    FDiags: TTyOptDiagArray;
    procedure EditChange(Sender: TObject);
    procedure ValidateClick(Sender: TObject);
    procedure FormatClick(Sender: TObject);
    procedure IssueDblClick(Sender: TObject);
  public
    constructor CreateFor(const AText: string);
    function EditedText: string;
  end;

constructor TTyChartOptionDialog.CreateFor(const AText: string);
var
  Bar: TPanel;
  Pad: Integer;

  procedure AddButton(const ACaption: string; ALeft: Integer; AClick: TNotifyEvent;
    AResult: TModalResult);
  var
    B: TButton;
  begin
    B := TButton.Create(Self);
    B.Parent := Bar;
    B.Caption := ACaption;
    if ALeft < 0 then
    begin
      B.Left := Bar.ClientWidth + ScaleValue(ALeft);
      B.Anchors := [akTop, akRight];
    end
    else B.Left := ScaleValue(ALeft);
    B.Top := Pad;
    B.Width := ScaleValue(96);
    B.Height := ScaleValue(30);
    B.Default := AResult = mrOK;
    B.Cancel := AResult = mrCancel;
    B.ModalResult := AResult;
    B.OnClick := AClick;
  end;

begin
  inherited CreateNew(nil);
  Caption := 'Chart Option (ECharts)';
  Position := poMainFormCenter;
  ClientWidth := ScaleValue(820);
  ClientHeight := ScaleValue(560);
  Constraints.MinWidth := ScaleValue(490);
  Constraints.MinHeight := ScaleValue(340);
  Pad := ScaleValue(12);
  Padding.SetBounds(Pad, Pad, Pad, Pad);

  Bar := TPanel.Create(Self);
  Bar.Parent := Self;
  Bar.BevelOuter := bvNone;
  Bar.Align := alBottom;
  Bar.Height := Pad + ScaleValue(30);
  AddButton('&Validate', 0, ValidateClick, mrNone);
  AddButton('&Format', 104, FormatClick, mrNone);
  AddButton('OK', -200, nil, mrOK);
  AddButton('Cancel', -96, nil, mrCancel);

  FIssues := TListBox.Create(Self);
  FIssues.Parent := Self;
  FIssues.IntegralHeight := False;
  FIssues.Height := ScaleValue(110);
  FIssues.Align := alBottom;
  FIssues.Margins.SetBounds(0, Pad, 0, 0);
  FIssues.AlignWithMargins := True;
  FIssues.Hint := 'Double-click an issue to select its location in the option.';
  FIssues.ShowHint := True;
  FIssues.OnDblClick := IssueDblClick;

  FOriginal := AText;
  FEdit := TMemo.Create(Self);
  FEdit.Parent := Self;
  FEdit.Align := alClient;
  FEdit.Font.Name := 'Consolas';
  FEdit.Font.Size := 10;
  FEdit.ScrollBars := ssBoth;
  FEdit.WordWrap := False;
  FEdit.WantTabs := True;
  FEdit.Text := AdjustLineBreaks(AText);
  FEdit.OnChange := EditChange;
  FEdit.TabOrder := 0;
  ActiveControl := FEdit;
  ValidateClick(nil);
end;

function TTyChartOptionDialog.EditedText: string;
begin
  { Windows edit controls use CRLF. Opening the editor and pressing OK
    must not change an option that used LF or mixed line endings. }
  Result := FEdit.Text;
  if Result = AdjustLineBreaks(FOriginal) then Result := FOriginal
  else if (Pos(#10, FOriginal) > 0) and (Pos(#13, FOriginal) = 0) then
    Result := AdjustLineBreaks(Result, tlbsLF);
end;

procedure TTyChartOptionDialog.EditChange(Sender: TObject);
begin
  { A diagnostic's offsets belong to the last validated text. }
  if Length(FDiags) = 0 then Exit;
  FDiags := nil;
  FIssues.Clear;
end;

procedure TTyChartOptionDialog.ValidateClick(Sender: TObject);
var
  D: TTyOptDiag;
  S: string;
  W, Extent: Integer;
begin
  FDiags := TyOptDiagnose(FEdit.Text);
  FIssues.Items.BeginUpdate;
  try
    FIssues.Clear;
    Extent := 0;
    FIssues.Canvas.Font := FIssues.Font;
    for D in FDiags do
    begin
      S := D.Text;
      if D.Line > 0 then S := Format('(%d, %d)  %s', [D.Line, D.Col, S]);
      FIssues.Items.Add(S);
      W := FIssues.Canvas.TextWidth(S) + ScaleValue(8);
      if W > Extent then Extent := W;
    end;
    FIssues.ScrollWidth := Extent;
  finally
    FIssues.Items.EndUpdate;
  end;
end;

procedure TTyChartOptionDialog.IssueDblClick(Sender: TObject);
var
  I, Start: Integer;
begin
  I := FIssues.ItemIndex;
  if (I < 0) or (I > High(FDiags)) or (FDiags[I].Line <= 0) then Exit;
  Start := FEdit.Perform(EM_LINEINDEX, FDiags[I].Line - 1, 0);
  if Start < 0 then Exit;
  ActiveControl := FEdit;
  if FDiags[I].Col > 0 then Inc(Start, FDiags[I].Col - 1);
  FEdit.SelStart := Start;
  FEdit.SelLength := FDiags[I].Len;
  FEdit.Perform(EM_SCROLLCARET, 0, 0);
end;

procedure TTyChartOptionDialog.FormatClick(Sender: TObject);
var
  Source, Formatted: string;
begin
  Source := FEdit.Text;
  if TyOptFormat(Source, Formatted) then
  begin
    if ((Pos('//', Source) > 0) or (Pos('/*', Source) > 0)) and
      (MessageDlg('Formatting removes comments and changes quoting. Continue?',
        mtConfirmation, [mbYes, mbNo], 0) <> mrYes) then Exit;
    FEdit.SelectAll;
    { Allow one-step Undo on 10.4, which predates TMemo.CanUndoSelText. }
    FEdit.Perform(EM_REPLACESEL, 1, NativeInt(PChar(AdjustLineBreaks(Formatted))));
    FEdit.SelStart := 0;
    ActiveControl := FEdit;
  end;
  ValidateClick(nil);
end;

function EditChartOption(var AText: string): Boolean;
var
  Dialog: TTyChartOptionDialog;
  Value: string;
begin
  Dialog := TTyChartOptionDialog.CreateFor(AText);
  try
    { As in Lazarus the user can save a work in progress. }
    if Dialog.ShowModal <> mrOK then Exit(False);
    Value := Dialog.EditedText;
    Result := Value <> AText;
    if Result then AText := Value;
  finally
    Dialog.Free;
  end;
end;
