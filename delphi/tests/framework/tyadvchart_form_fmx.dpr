program tyadvchart_form_fmx;
{$APPTYPE CONSOLE}
uses
  System.SysUtils, FMX.Forms,
  ChartWindow in '..\..\..\examples\delphi\fmx\ChartWindow.pas';

begin
  try
    Application.Initialize;
    MainWindow := TChartWindow.Create(nil);
    try
      if MainWindow.Chart = nil then raise Exception.Create('Chart was not loaded');
      if MainWindow.Chart.OptionError <> '' then raise Exception.Create(MainWindow.Chart.OptionError);
      if Pos('Monthly orders', MainWindow.Chart.Option) = 0 then raise Exception.Create('Lost Option');
      if ParamCount > 0 then MainWindow.Chart.SaveToFile(ParamStr(1));
      WriteLn('FORM OK');
    finally
      MainWindow.Free;
    end;
  except
    on E: Exception do
    begin
      WriteLn(E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
