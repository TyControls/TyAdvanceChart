program tyadvchart_dialogs;

{ Run once with -DTY_FMX and once without. No modal loops or file writes. }
{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.Classes, System.UITypes,
  {$IFDEF TY_FMX}
  FMX.Forms, FMX.Memo, FMX.StdCtrls, FMX.Dialogs,
  FMX.tyControls.AdvanceChart.ToolboxDlg,
  {$ELSE}
  Vcl.Forms, Vcl.StdCtrls, Vcl.Dialogs,
  Vcl.tyControls.AdvanceChart.ToolboxDlg,
  {$ENDIF}
  tyControls.AdvanceChart.Handlers;

procedure Check(OK: Boolean; const What: string);
begin
  if not OK then raise Exception.Create(What);
end;

function ButtonText(Form: TForm; Which: TModalResult): string;
var
  I: Integer;
  Button: TButton;
begin
  for I := 0 to Form.ComponentCount - 1 do
    if Form.Components[I] is TButton then
    begin
      Button := TButton(Form.Components[I]);
      if Button.ModalResult = Which then
        Exit(Button.{$IFDEF TY_FMX}Text{$ELSE}Caption{$ENDIF});
    end;
  Result := '';
end;

procedure CheckDataView;
var
  Form: TForm;
  Memo: TMemo;
  Data: TTyChartDataViewContent;
  Supplied: TButton;
begin
  Form := TyBuildDataViewDialog('Chart', 'A'#9'B'#10'1'#9'2', False, 'Exit', 'Apply', Memo);
  try
    Check(Form.Caption = 'Chart', 'title');
    Check(ButtonText(Form, mrOK) = 'Apply', 'refresh caption');
    Check(ButtonText(Form, mrCancel) = 'Exit', 'close caption');
    Check(not Memo.ReadOnly and not Memo.WordWrap, 'editable plain text');
    Check((Memo.Lines.Count = 2) and (Memo.Lines[1] = '1'#9'2'), 'LF and tabs');
  finally
    Form.Free;
  end;

  Data := Default(TTyChartDataViewContent);
  Data.Kind := cdvText;
  Data.Text := 'Read only';
  Form := TyBuildDataViewContentDialog('', Data, True, True, 'Done', 'Apply', Memo);
  try
    Check(Memo.ReadOnly and (ButtonText(Form, mrOK) = ''), 'readOnly wins');
    Check(ButtonText(Form, mrCancel) = 'Done', 'read-only close');
  finally
    Form.Free;
  end;
  Form := TyBuildDataViewContentDialog('', Data, False, False, 'End', 'Apply', Memo);
  try
    Check(Memo.ReadOnly, 'no handler to read edits');
  finally
    Form.Free;
  end;

  Data.Kind := cdvHtml;
  Data.Text := 'A &amp; B<table><caption>Sales</caption><tr><th>X</th><th>Y</th></tr>' +
    '<tr><td>1</td><td>2</td></tr></table>';
  Form := TyBuildDataViewContentDialog('', Data, False, True, '', '', Memo);
  try
    Check(Memo.ReadOnly and (Pos('A & B', Memo.Text) > 0), 'HTML plain text');
    Check((Pos('Sales', Memo.Text) > 0) and (Pos('X'#9'Y', Memo.Text) > 0)
      and (Pos('1'#9'2', Memo.Text) > 0), 'HTML table as TSV');
  finally
    Form.Free;
  end;

  Data.Kind := cdvTable;
  Data.Text := '';
  SetLength(Data.Tables, 1);
  SetLength(Data.Tables[0].Rows, 1, 2);
  Data.Tables[0].Rows[0][1] := 'B';
  Form := TyBuildDataViewContentDialog('', Data, False, True, '', '', Memo);
  try
    Check(Memo.ReadOnly and (Memo.Text = #9'B'), 'read-only TSV preserves empty cells');
  finally
    Form.Free;
  end;

  Supplied := TButton.Create(nil);
  try
    Data.Kind := cdvControl;
    Data.Control := Supplied;
    Form := TyBuildDataViewContentDialog('', Data, False, True, '', '', Memo);
    try
      Check((Memo = nil) and (Supplied.Parent <> nil), 'host supplied control');
    finally
      Form.Free;
    end;
    Check((Supplied.Owner = nil) and (Supplied.Parent = nil), 'return control to caller');
  finally
    Supplied.Free;
  end;
end;

procedure CheckSave;
var
  Dialog: TSaveDialog;
begin
  Dialog := TyBuildImageSaveDialog('chart.jpeg', 'jpeg');
  try
    Check((Dialog.FileName = 'chart.jpeg') and (Dialog.DefaultExt = 'jpeg') and
      (Dialog.FilterIndex = 2), 'JPEG selected');
    Check(TOpenOption.ofOverwritePrompt in Dialog.Options, 'check before overwriting');
  finally
    Dialog.Free;
  end;
  Dialog := TyBuildImageSaveDialog('chart.webp', 'webp');
  try
    Check((Dialog.FileName = 'chart.png') and (Dialog.DefaultExt = 'png') and
      (Dialog.FilterIndex = 1), 'PNG fallback');
  finally
    Dialog.Free;
  end;
end;

begin
  try
    Application.Initialize;
    CheckDataView;
    CheckSave;
    WriteLn('Toolbox dialogs OK');
  except
    on E: Exception do
    begin
      WriteLn(E.ClassName, ': ', E.Message);
      Halt(1);
    end;
  end;
end.
