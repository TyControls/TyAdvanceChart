unit test.advchart.formfiles;
{$mode objfpc}{$H+}

{ A form file saved before phase 1 of the Delphi port still loads.

  The Lazarus example's form file is examples/lazarus/umain.lfm. Building
  the example does not parse it. Here it is read the way the LCL reads a form: the text turned
  into the binary form, then a TReader reads it into a form made with CreateNew. Every class the
  file names must be found among the classes below, and every property it sets must exist on
  the class it is set on; either missing fails the read. Event handler names are let through
  (the form here has no methods). The second test renames one property and expects the read to
  fail, so the first one cannot pass by reading nothing.

  CFormClasses mirrors the classes umain.lfm names: a new class in that form must be added there.

  The form holds a TSynEdit and its highlighter, so the test runner requires SynEdit, as the
  example does. }

interface

uses
  Classes, SysUtils, Types, fpcunit, testregistry, LResources, Controls, Forms, ExtCtrls,
  SynEdit, SynHighlighterJScript,
  tyControls.Form, tyControls.FormSurface, tyControls.Button, tyControls.ComboBox,
  tyControls.ToggleSwitch, tyControls.TyLabel, tyControls.ListBox, tyControls.TabSet,
  tyControls.TabStrip, tyControls.Panel, tyControls.Splitter,
  tyControls.AdvanceChart,
  test.support.rtl;

type
  TAdvChartFormFileTest = class(TTestCase)
  private
    FHandlers: TStringList;
    procedure FindMethod(AReader: TReader; const AMethodName: string; var AAddress: CodePointer;
      var AError: Boolean);
    procedure FindComponentClass(AReader: TReader; const AClassName: string;
      var AComponentClass: TComponentClass);
    procedure ReadForm(const AText: string; AForm: TForm);
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestTheExampleFormLoads;
    procedure TestAnUnknownPropertyFails;
    procedure TestCategoryTabsThatDoNotFitCanBeReached;
    procedure TestASplitterBesideEachPaneResizesIt;
    procedure TestTheExampleShipsTheWholeChineseCatalogue;
    procedure TestEveryCaptionOfTheExampleHasItsChinese;
  end;

implementation

type
  { a splitter's mouse handlers are protected }
  TSplitterAccess = class(TTySplitter);

const
  { the classes umain.lfm names, but its own form's: TyControls', the chart's, the LCL's and SynEdit's }
  CFormClasses: array[0..13] of TComponentClass = (
    { the example's form still uses TTyFormSurface, which TyControls has deprecated }
    {$PUSH}{$WARN 5066 OFF}
    TTyFormSurface,
    {$POP}
    TTyTitleBar, TTyToggleSwitch, TTyComboBox, TTyTabSet, TTyListBox, TSynEdit, TSynJScriptSyn,
    TTyButton, TTyAdvanceChart, TTyLabel, TTimer, TTyPanel, TTySplitter);

function ExampleFormFile: string;
begin
  Result := ExtractFilePath(ParamStr(0)) + '..' + PathDelim + 'examples' + PathDelim + 'lazarus'
    + PathDelim + 'umain.lfm';
end;

{ how many lines of AText start, after their indent, with APrefix }
function CountLinesStarting(const AText, APrefix: string): Integer;
var
  lines: TStringList;
  i: Integer;
begin
  Result := 0;
  lines := TStringList.Create;
  try
    lines.Text := AText;
    for i := 0 to lines.Count - 1 do
      if Pos(APrefix, TrimLeft(lines[i])) = 1 then
        Inc(Result);
  finally
    lines.Free;
  end;
end;

procedure TAdvChartFormFileTest.SetUp;
begin
  FHandlers := TStringList.Create;
end;

procedure TAdvChartFormFileTest.TearDown;
begin
  FreeAndNil(FHandlers);
end;

procedure TAdvChartFormFileTest.FindMethod(AReader: TReader; const AMethodName: string;
  var AAddress: CodePointer; var AError: Boolean);
begin
  FHandlers.Add(AMethodName);
  AError := False;
end;

procedure TAdvChartFormFileTest.FindComponentClass(AReader: TReader; const AClassName: string;
  var AComponentClass: TComponentClass);
var
  i: Integer;
begin
  for i := Low(CFormClasses) to High(CFormClasses) do
    if CFormClasses[i].ClassNameIs(AClassName) then
    begin
      AComponentClass := CFormClasses[i];
      Exit;
    end;
end;

procedure TAdvChartFormFileTest.ReadForm(const AText: string; AForm: TForm);
var
  src: TStringStream;
  bin: TMemoryStream;
  reader: TReader;
begin
  src := TStringStream.Create(AText);
  bin := TMemoryStream.Create;
  try
    LRSObjectTextToBinary(src, bin);
    bin.Position := 0;
    reader := TReader.Create(bin, 4096);
    try
      reader.OnFindMethod := @FindMethod;
      reader.OnFindComponentClass := @FindComponentClass;
      reader.ReadRootComponent(AForm);
    finally
      reader.Free;
    end;
  finally
    bin.Free;
    src.Free;
  end;
end;

procedure TAdvChartFormFileTest.TestTheExampleFormLoads;
var
  text: string;
  form: TTyForm;
begin
  text := TyTestReadText(ExampleFormFile);
  form := TTyForm.CreateNew(nil);
  try
    ReadForm(text, form);
    AssertEquals('every object in the file is made, owned by the form',
      CountLinesStarting(text, 'object ') - 1, form.ComponentCount);
    AssertTrue('the chart is a TTyAdvanceChart', form.FindComponent('Chart') is TTyAdvanceChart);
    AssertTrue('the chart sits in its pane',
      TControl(form.FindComponent('Chart')).Parent = form.FindComponent('ChartPane'));
    AssertTrue('and the panes'' host on the surface',
      TControl(form.FindComponent('Body')).Parent = form.FindComponent('Surface'));
    AssertEquals('a property of a control two levels down', 'Dark',
      TTyToggleSwitch(form.FindComponent('DarkSwitch')).Caption);
    AssertTrue('the form''s TitleBar reference is resolved',
      form.TitleBar = form.FindComponent('TitleBar1'));
    AssertTrue('the editor''s Highlighter reference is resolved',
      TSynEdit(form.FindComponent('OptionEdit')).Highlighter = form.FindComponent('JsonHighlighter'));
    AssertEquals('every event handler name in the file was let through',
      CountLinesStarting(text, 'On'), FHandlers.Count);
  finally
    form.Free;
  end;
end;

procedure TAdvChartFormFileTest.TestAnUnknownPropertyFails;
const
  CProperty = 'ShowTabsMenuButton = True';
  CRenamed = 'ShowTabsMenuButtons = True';
var
  text, msg: string;
  form: TTyForm;
begin
  text := TyTestReadText(ExampleFormFile);
  AssertEquals('the property renamed is set once in the file', 1,
    CountLinesStarting(text, CProperty));
  text := StringReplace(text, CProperty, CRenamed, []);
  msg := '';
  form := TTyForm.CreateNew(nil);
  try
    try
      ReadForm(text, form);
    except
      on E: EReadError do
        msg := E.Message;
    end;
  finally
    form.Free;
  end;
  AssertTrue('a property TTyTabSet does not have fails the read', msg <> '');
  AssertTrue('the failure names the property: ' + msg, Pos('ShowTabsMenuButtons', msg) > 0);
end;

{ The gallery has more categories than the strip is wide (25 of them, at the form's 1180 px).
  The strip is one row high, so tabs folded onto a second row were cut off, and a folding strip
  has no arrows. }
procedure TAdvChartFormFileTest.TestCategoryTabsThatDoNotFitCanBeReached;
var
  form: TTyForm;
  tabs: TTyTabSet;
  i, last: Integer;
  r: TRect;
begin
  form := TTyForm.CreateNew(nil);
  try
    ReadForm(TyTestReadText(ExampleFormFile), form);
    tabs := form.FindComponent('CatTabs') as TTyTabSet;
    for i := 1 to 40 do
      tabs.Tabs.Add('category ' + IntToStr(i));
    last := tabs.Tabs.Count - 1;
    AssertFalse('an arrow leads to the tabs past the end of the strip',
      IsRectEmpty(tabs.TyTabScrollRightRect));
    AssertFalse('a button lists every tab', IsRectEmpty(tabs.TabButtonRect(tbkMenu)));
    AssertEquals('and its menu has an item for each', tabs.Tabs.Count, tabs.TabsMenu.Items.Count);
    tabs.TabIndex := last;
    r := tabs.TabRect(last);
    AssertFalse('the last tab, once it is the current one, has a place', IsRectEmpty(r));
    AssertTrue(Format('and that place is inside the strip: %d,%d-%d,%d in %dx%d',
      [r.Left, r.Top, r.Right, r.Bottom, tabs.Width, tabs.Height]),
      (r.Left >= 0) and (r.Top >= 0) and (r.Right <= tabs.Width) and (r.Bottom <= tabs.Height));
  finally
    form.Free;
  end;
end;

{ The list, the option editor and the notes each have a splitter on the side they share with
  the next pane. A drag is driven through the splitter's own mouse handlers. }
procedure TAdvChartFormFileTest.TestASplitterBesideEachPaneResizesIt;
var
  form: TTyForm;

  procedure Drag(const ASplitter, APane: string; ADx, ADy, AGrowth: Integer);
  var
    splitter: TSplitterAccess;
    pane: TControl;
    before, after: Integer;
  begin
    AssertTrue(ASplitter + ' is a splitter', form.FindComponent(ASplitter) is TTySplitter);
    splitter := TSplitterAccess(form.FindComponent(ASplitter));
    AssertTrue(APane + ' is a control', form.FindComponent(APane) is TControl);
    pane := TControl(form.FindComponent(APane));
    if ADx <> 0 then before := pane.Width else before := pane.Height;
    splitter.MouseDown(mbLeft, [ssLeft], 2, 2);
    splitter.MouseMove([ssLeft], 2 + ADx, 2 + ADy);
    splitter.MouseUp(mbLeft, [], 2 + ADx, 2 + ADy);
    if ADx <> 0 then after := pane.Width else after := pane.Height;
    AssertEquals('dragging ' + ASplitter + ' resizes ' + APane, before + AGrowth, after);
  end;

begin
  form := TTyForm.CreateNew(nil);
  try
    ReadForm(TyTestReadText(ExampleFormFile), form);
    Drag('SplitList', 'ExampleList', 40, 0, 40);
    Drag('SplitEdit', 'EditPane', -30, 0, -30);
    { the notes are under the chart: dragging their splitter up makes them taller }
    Drag('SplitNotes', 'LblStatus', 0, -25, 25);
  finally
    form.Free;
  end;
end;

{ docs/lazarus.md: an application ships the chart's catalogue under a name without dots. The
  example's copy was made once and had 31 of the 182 strings. }
procedure TAdvChartFormFileTest.TestTheExampleShipsTheWholeChineseCatalogue;
var
  root: string;
  ours, theirs: TStringList;
  i: Integer;
begin
  root := ExtractFilePath(ParamStr(0)) + '..' + PathDelim;
  ours := TStringList.Create;
  theirs := TStringList.Create;
  try
    ours.Text := TyTestReadText(root + 'languages' + PathDelim
      + 'tycontrols.advancechart.strconsts.zh_CN.po');
    theirs.Text := TyTestReadText(root + 'examples' + PathDelim + 'lazarus' + PathDelim
      + 'languages' + PathDelim + 'tycontrols_advancechart.zh_CN.po');
    AssertTrue('the catalogue has something in it', ours.Count > 100);
    AssertEquals('as many lines: copy languages/tycontrols.advancechart.strconsts.zh_CN.po again',
      ours.Count, theirs.Count);
    for i := 0 to ours.Count - 1 do
      AssertEquals(Format('line %d', [i + 1]), ours[i], theirs[i]);
  finally
    theirs.Free;
    ours.Free;
  end;
end;

{ The form's captions are looked up by the control's name; the msgid beside it is the caption the
  Chinese was written for. }
procedure TAdvChartFormFileTest.TestEveryCaptionOfTheExampleHasItsChinese;
const
  CCaption = 'Caption = ';
var
  frm, po: TStringList;
  i, k, seen: Integer;
  line, name, caption: string;
begin
  frm := TStringList.Create;
  po := TStringList.Create;
  try
    frm.Text := TyTestReadText(ExampleFormFile);
    po.Text := TyTestReadText(ExtractFilePath(ExampleFormFile) + 'languages' + PathDelim
      + 'advchart_example.zh_CN.po');
    name := '';
    seen := 0;
    for i := 0 to frm.Count - 1 do
    begin
      line := Trim(frm[i]);
      { a control's own properties come before the controls in it }
      if Pos('object ', line) = 1 then
        name := Copy(line, 8, Pos(':', line) - 8);
      if Pos(CCaption, line) <> 1 then Continue;
      caption := AnsiDequotedStr(Copy(line, Length(CCaption) + 1, MaxInt), '''');
      if caption = '' then Continue;
      Inc(seen);
      if name = 'MainForm' then line := '#: tmainform.caption'
      else line := '#: tmainform.' + LowerCase(name) + '.caption';
      k := po.IndexOf(line);
      AssertTrue(name + ' has an entry', (k >= 0) and (k + 2 < po.Count));
      AssertEquals(name + ': written for the caption it has', 'msgid "' + caption + '"', po[k + 1]);
      AssertTrue(name + ': translated', (Pos('msgstr "', po[k + 2]) = 1) and (po[k + 2] <> 'msgstr ""'));
    end;
    AssertEquals('captions seen', 6, seen);
  finally
    po.Free;
    frm.Free;
  end;
end;

initialization
  RegisterTest(TAdvChartFormFileTest);
end.
