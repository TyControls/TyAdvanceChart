program tyadvchart_optioneditor;

{ Both IDEs host the editor in VCL. Exercise the real controls without
  loading designide, showing modal windows or registering any packages. }
{$APPTYPE CONSOLE}

uses
  System.Classes, System.SysUtils, System.UITypes, Winapi.Messages,
  Vcl.Forms, Vcl.Controls, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Dialogs,
  tyControls.AdvanceChart.Diagnose;

{$I ..\..\design\tyControls.AdvanceChart.OptionEditor.inc}

procedure Check(OK: Boolean; const What: string);
begin
  if not OK then raise Exception.Create(What);
end;

procedure CheckEditor;
const
  Original = '{'#10'  title: {text: "销售额"},'#10'  xAxis: {axisLabl: {}}, yAxis: {}'#10'}  ';
  Incomplete = '{xAxis: {';
var
  Editor: TTyChartOptionDialog;
  Formatted: string;
begin
  Editor := TTyChartOptionDialog.CreateFor(Original);
  try
    Check(not Editor.FEdit.WordWrap and (Editor.FEdit.Lines.Count = 4), 'multiline');
    Check(Editor.EditedText = Original, 'preserve untouched LF, Unicode and whitespace');
    Check((Editor.FIssues.Items.Count > 0) and
      (Pos('axisLabl', Editor.FIssues.Items[0]) > 0), 'initial validation');
    Editor.FIssues.ItemIndex := 0;
    Editor.IssueDblClick(nil);
    Check(Editor.FEdit.SelText = 'axisLabl', 'select diagnostic location');
    Editor.FEdit.Text := Incomplete;
    Editor.FormatClick(nil);
    Check((Editor.EditedText = Incomplete) and (Editor.FIssues.Items.Count = 1)
      and (Editor.FDiags[0].Kind = odkParseError), 'invalid format preserves text and explains error');
    Editor.FEdit.Text := '{xAxis:{show:true},yAxis:{}}';
    Editor.ValidateClick(nil);
    Check((Editor.FIssues.Items.Count = 1) and (Editor.FDiags[0].Kind = odkAllClear),
      'show successful validation');
    Check(TyOptFormat(Editor.FEdit.Text, Formatted), 'format fixture');
    Editor.FormatClick(nil);
    Check((Editor.FEdit.Text = AdjustLineBreaks(Formatted)) and (Editor.FEdit.Lines.Count > 1),
      'format with chart parser');
    Editor.FEdit.Undo;
    Check(Editor.EditedText = '{xAxis:{show:true},yAxis:{}}', 'formatting can be undone');
  finally
    Editor.Free;
  end;
end;

begin
  try
    Application.Initialize;
    CheckEditor;
    WriteLn('Option editor OK');
  except
    on E: Exception do
    begin
      WriteLn(E.ClassName, ': ', E.Message);
      Halt(1);
    end;
  end;
end.
