program FirstChartVcl;

uses
  Vcl.Forms,
  ChartWindow in 'ChartWindow.pas' {MainWindow};

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TChartWindow, MainWindow);
  Application.Run;
end.
