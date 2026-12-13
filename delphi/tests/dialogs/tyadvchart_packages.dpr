program tyadvchart_packages;

{ scripts/delphi-packages.py --build links this program to both sets of
  runtime packages at once. Neither the IDE nor its settings are touched. }
{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.Classes, System.TypInfo, Winapi.Windows,
  Vcl.Forms, Vcl.Controls, FMX.Forms, FMX.Types,
  Vcl.tyControls.AdvanceChart, FMX.tyControls.AdvanceChart;

type
  TVclChart = Vcl.tyControls.AdvanceChart.TTyAdvanceChart;
  TFmxChart = FMX.tyControls.AdvanceChart.TTyAdvanceChart;

procedure Check(OK: Boolean; const What: string);
begin
  if not OK then raise Exception.Create(What);
end;

procedure CheckChart(Group: TPersistentClass; Chart: TComponentClass; const Suffix: string);
const
  OptionText = '{'#13#10'  title: {text: "销售额"},'#13#10'  series: []'#13#10'}';
var
  Original, Copy: TComponent;
  Text, Binary: TMemoryStream;
  {$IFNDEF TY_RUNTIME_ONLY}Design: HMODULE;{$ENDIF}
begin
  Check(GetModuleHandle(PChar('TyAdvanceChart' + Suffix + '.bpl')) <> 0, 'runtime BPL ' + Suffix);
  ActivateClassGroup(Group);
  Check(GetClass('TTyAdvanceChart') = Chart, 'class group ' + Suffix);
  Original := Chart.Create(nil);
  try
    SetStrProp(Original, 'Option', OptionText);
    Binary := TMemoryStream.Create;
    try
      Binary.WriteComponent(Original);
      Binary.Position := 0;
      Text := TMemoryStream.Create;
      try
        ObjectBinaryToText(Binary, Text);
        Binary.Clear;
        Text.Position := 0;
        ObjectTextToBinary(Text, Binary);
      finally
        Text.Free;
      end;
      Binary.Position := 0;
      Copy := Binary.ReadComponent(nil);
      try
        Check(Copy.ClassType = Chart, 'streamed class ' + Suffix);
        Check(GetStrProp(Copy, 'Option') = OptionText, 'streamed Option ' + Suffix);
      finally
        Copy.Free;
      end;
    finally
      Binary.Free;
    end;
  finally
    Original.Free;
  end;

  {$IFNDEF TY_RUNTIME_ONLY}
  { Resolve imports as well as palette resources, without registering in the IDE. }
  Design := LoadLibrary(PChar('dclTyAdvanceChart' + Suffix + '.bpl'));
  if Design = 0 then
    raise Exception.CreateFmt('design BPL %s: %s', [Suffix, SysErrorMessage(GetLastError)]);
  try
    Check(FindResource(Design, 'TTYADVANCECHART', RT_BITMAP) <> 0, 'palette bitmap ' + Suffix);
    Check(FindResource(Design, 'TTYADVANCECHART128_PNG', RT_RCDATA) <> 0, 'palette PNG ' + Suffix);
  finally
    FreeLibrary(Design);
  end;
  {$ENDIF}
end;

begin
  SetErrorMode(SEM_FAILCRITICALERRORS or SEM_NOOPENFILEERRORBOX);
  try
    Vcl.Forms.Application.Initialize;
    FMX.Forms.Application.Initialize;
    System.Classes.RegisterClass(TVclChart);
    System.Classes.RegisterClass(TFmxChart);
    CheckChart(Vcl.Controls.TControl, TVclChart, 'Vcl');
    CheckChart(FMX.Types.TFmxObject, TFmxChart, 'FMX');
    WriteLn('VCL and FMX package streaming OK');
  except
    on E: Exception do
    begin
      WriteLn(E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
