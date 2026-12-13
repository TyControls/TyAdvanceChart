type
  TTyChartOptionProperty = class(TStringProperty)
  public
    function GetAttributes: TPropertyAttributes; override;
    procedure Edit; override;
  end;

  TTyAdvanceChartEditor = class(TComponentEditor)
  public
    function GetVerbCount: Integer; override;
    function GetVerb(Index: Integer): string; override;
    procedure ExecuteVerb(Index: Integer); override;
  end;

function TTyChartOptionProperty.GetAttributes: TPropertyAttributes;
begin
  Result := inherited GetAttributes + [paDialog];
end;

procedure TTyChartOptionProperty.Edit;
var
  S: string;
begin
  S := GetStrValue;
  if EditChartOption(S) then SetStrValue(S);
end;

function TTyAdvanceChartEditor.GetVerbCount: Integer;
begin
  Result := 1;
end;

function TTyAdvanceChartEditor.GetVerb(Index: Integer): string;
begin
  Result := 'Edit chart Option...';
end;

procedure TTyAdvanceChartEditor.ExecuteVerb(Index: Integer);
var
  Chart: TTyAdvanceChart;
  S: string;
begin
  if Index <> 0 then Exit;
  Chart := Component as TTyAdvanceChart;
  S := Chart.Option;
  if EditChartOption(S) then
  begin
    Chart.Option := S;
    Designer.Modified;
  end;
end;

procedure Register;
begin
  RegisterComponents('TyControls Shapes & Charts', [TTyAdvanceChart]);
  RegisterComponentEditor(TTyAdvanceChart, TTyAdvanceChartEditor);
  RegisterPropertyEditor(TypeInfo(string), TTyCustomAdvanceChart, 'Option',
    TTyChartOptionProperty);
end;
