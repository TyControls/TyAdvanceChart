{ The toolbox calls these through its three virtual dialog methods. Both
  frameworks use a single text page. A handler can also supply its own control. }
interface

uses
  System.Classes, System.SysUtils, System.UITypes,
  {$IFDEF TY_DIALOG_FMX}
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Layouts, FMX.StdCtrls, FMX.Memo, FMX.Dialogs,
  {$ELSE}
  Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls, Vcl.StdCtrls, Vcl.Dialogs,
  {$ENDIF}
  tyControls.AdvanceChart.Handlers;

function TyShowDataViewDialog(const ATitle: string; var AText: string;
  AReadOnly: Boolean; const ACloseCaption, ARefreshCaption: string): Boolean;
function TyShowDataViewContentDialog(const ATitle: string;
  var AContent: TTyChartDataViewContent; AReadOnly, AEditable: Boolean;
  const ACloseCaption, ARefreshCaption: string): Boolean;
function TyAskImageFileName(var AFileName: string; const AType: string): Boolean;

{ The caller owns the returned form or dialog. AMemo is nil for a custom control. }
function TyBuildDataViewDialog(const ATitle, AText: string; AReadOnly: Boolean;
  const ACloseCaption, ARefreshCaption: string; out AMemo: TMemo): TForm;
function TyBuildDataViewContentDialog(const ATitle: string;
  const AContent: TTyChartDataViewContent; AReadOnly, AEditable: Boolean;
  const ACloseCaption, ARefreshCaption: string; out AMemo: TMemo): TForm;
function TyBuildImageSaveDialog(const AFileName, AType: string): TSaveDialog;

implementation

uses
  tyControls.AdvanceChart.TipHtml, tyControls.AdvanceChart.StrConsts;

type
  TTyDataViewForm = class(TForm)
  private
    FHosted: TControl;
  public
    destructor Destroy; override;
  end;

destructor TTyDataViewForm.Destroy;
begin
  { The handler reads the control after ShowModal returns. It is the chart's
    job to free an ownerless control once the handler has run. }
  if FHosted <> nil then FHosted.Parent := nil;
  inherited;
end;

function DataViewText(const AContent: TTyChartDataViewContent): string;
var
  Tables: TTyChartDataViewTables;
  Outside: string;
  Lines: TStringList;
  I, J: Integer;
begin
  if AContent.Kind = cdvText then Exit(AContent.Text);
  Lines := TStringList.Create;
  try
    Tables := AContent.Tables;
    if AContent.Kind = cdvHtml then
    begin
      Tables := TyHtmlTables(AContent.Text, Outside);
      Outside := TyHtmlPlainText(Outside);
      if Trim(Outside) <> '' then Lines.Add(Outside);
    end;
    for I := 0 to High(Tables) do
    begin
      if Lines.Count > 0 then Lines.Add('');
      if Tables[I].Caption <> '' then Lines.Add(Tables[I].Caption);
      if Length(Tables[I].Header) > 0 then Lines.Add(string.Join(#9, Tables[I].Header));
      for J := 0 to High(Tables[I].Rows) do
        Lines.Add(string.Join(#9, Tables[I].Rows[J]));
    end;
    Lines.TrailingLineBreak := False;
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

function TyBuildDataViewContentDialog(const ATitle: string;
  const AContent: TTyChartDataViewContent; AReadOnly, AEditable: Boolean;
  const ACloseCaption, ARefreshCaption: string; out AMemo: TMemo): TForm;
var
  Dialog: TTyDataViewForm;
  Bar: {$IFDEF TY_DIALOG_FMX}TLayout{$ELSE}TPanel{$ENDIF};

  function Px(N: Integer): Integer;
  begin
    {$IFDEF TY_DIALOG_FMX}
    Result := N;
    {$ELSE}
    Result := Dialog.ScaleValue(N);
    {$ENDIF}
  end;

  procedure AddButton(const ACaption: string; AResult: TModalResult);
  var
    Button: TButton;
  begin
    Button := TButton.Create(Dialog);
    Button.Parent := Bar;
    Button.Width := Px(108);
    Button.Default := (AResult = mrOK) or AReadOnly;
    Button.Cancel := AResult = mrCancel;
    Button.ModalResult := AResult;
    Button.Margins.Top := Px(10);
    Button.Margins.Left := Px(8);
    {$IFDEF TY_DIALOG_FMX}
    Button.Text := ACaption;
    Button.Align := TAlignLayout.Right;
    {$ELSE}
    Button.Caption := ACaption;
    Button.Margins.Right := 0;
    Button.Margins.Bottom := 0;
    Button.AlignWithMargins := True;
    Button.Align := alRight;
    {$ENDIF}
  end;

begin
  AMemo := nil;
  Dialog := TTyDataViewForm.CreateNew(nil);
  try
    Dialog.Caption := ATitle;
    Dialog.ClientWidth := Px(680);
    Dialog.ClientHeight := Px(460);
    {$IFDEF TY_DIALOG_FMX}
    Dialog.Position := TFormPosition.MainFormCenter;
    Bar := TLayout.Create(Dialog);
    Bar.Parent := Dialog;
    Bar.Align := TAlignLayout.Bottom;
    Bar.Margins.Left := 12;
    Bar.Margins.Right := 12;
    Bar.Margins.Bottom := 12;
    {$ELSE}
    Dialog.Position := poMainFormCenter;
    Dialog.Padding.SetBounds(Px(12), Px(12), Px(12), Px(12));
    Dialog.Constraints.MinWidth := Px(320);
    Dialog.Constraints.MinHeight := Px(200);
    Bar := TPanel.Create(Dialog);
    Bar.Parent := Dialog;
    Bar.BevelOuter := bvNone;
    Bar.Align := alBottom;
    {$ENDIF}
    Bar.Height := Px(40);
    if not AReadOnly then AddButton(ARefreshCaption, mrOK);
    AddButton(ACloseCaption, mrCancel);
    if (AContent.Kind = cdvControl) and (AContent.Control is TControl) then
    begin
      Dialog.FHosted := TControl(AContent.Control);
      Dialog.FHosted.Parent := Dialog;
      Dialog.FHosted.Align := {$IFDEF TY_DIALOG_FMX}TAlignLayout.Client{$ELSE}alClient{$ENDIF};
    end
    else
    begin
      AMemo := TMemo.Create(Dialog);
      AMemo.Parent := Dialog;
      {$IFDEF TY_DIALOG_FMX}
      AMemo.Align := TAlignLayout.Client;
      AMemo.Margins.Left := 12;
      AMemo.Margins.Top := 12;
      AMemo.Margins.Right := 12;
      AMemo.StyledSettings := AMemo.StyledSettings - [TStyledSetting.Family];
      AMemo.TextSettings.Font.Family := 'Consolas';
      {$ELSE}
      AMemo.Align := alClient;
      AMemo.ScrollBars := ssBoth;
      AMemo.WantTabs := True;
      AMemo.Font.Name := 'Consolas';
      {$ENDIF}
      AMemo.WordWrap := False;
      AMemo.ReadOnly := AReadOnly or not AEditable or (AContent.Kind <> cdvText);
      AMemo.Text := AdjustLineBreaks(DataViewText(AContent));
      Dialog.ActiveControl := AMemo;
    end;
    Result := Dialog;
  except
    Dialog.Free;
    raise;
  end;
end;

function TyBuildDataViewDialog(const ATitle, AText: string; AReadOnly: Boolean;
  const ACloseCaption, ARefreshCaption: string; out AMemo: TMemo): TForm;
var
  Data: TTyChartDataViewContent;
begin
  Data := Default(TTyChartDataViewContent);
  Data.Kind := cdvText;
  Data.Text := AText;
  Result := TyBuildDataViewContentDialog(ATitle, Data, AReadOnly, not AReadOnly,
    ACloseCaption, ARefreshCaption, AMemo);
end;

function TyShowDataViewContentDialog(const ATitle: string;
  var AContent: TTyChartDataViewContent; AReadOnly, AEditable: Boolean;
  const ACloseCaption, ARefreshCaption: string): Boolean;
var
  Dialog: TForm;
  Memo: TMemo;
begin
  Dialog := TyBuildDataViewContentDialog(ATitle, AContent, AReadOnly, AEditable,
    ACloseCaption, ARefreshCaption, Memo);
  try
    Result := (Dialog.ShowModal = mrOK) and not AReadOnly;
    if Result and AEditable and (AContent.Kind = cdvText) then
      AContent.Text := AdjustLineBreaks(Memo.Text, tlbsLF);
  finally
    Dialog.Free;
  end;
end;

function TyShowDataViewDialog(const ATitle: string; var AText: string;
  AReadOnly: Boolean; const ACloseCaption, ARefreshCaption: string): Boolean;
var
  Data: TTyChartDataViewContent;
begin
  Data := Default(TTyChartDataViewContent);
  Data.Kind := cdvText;
  Data.Text := AText;
  Result := TyShowDataViewContentDialog(ATitle, Data, AReadOnly, not AReadOnly,
    ACloseCaption, ARefreshCaption);
  if Result then AText := Data.Text;
end;

function TyBuildImageSaveDialog(const AFileName, AType: string): TSaveDialog;
begin
  Result := TSaveDialog.Create(nil);
  try
    Result.Filter := rsTyChartToolboxImageFilter;
    Result.Options := Result.Options + [TOpenOption.ofOverwritePrompt, TOpenOption.ofNoChangeDir];
    Result.FileName := AFileName;
    if AType = 'jpeg' then
    begin
      Result.FilterIndex := 2;
      Result.DefaultExt := 'jpeg';
    end
    else
    begin
      { Delphi exports unsupported types (including WebP) as PNG. }
      Result.DefaultExt := 'png';
      if (AType <> 'png') and (ExtractFileExt(AFileName) = '.' + AType) then
        Result.FileName := ChangeFileExt(AFileName, '.png');
    end;
  except
    Result.Free;
    raise;
  end;
end;

function TyAskImageFileName(var AFileName: string; const AType: string): Boolean;
var
  Dialog: TSaveDialog;
begin
  Dialog := TyBuildImageSaveDialog(AFileName, AType);
  try
    Result := Dialog.Execute;
    if Result then AFileName := Dialog.FileName;
  finally
    Dialog.Free;
  end;
end;

end.
