unit ChartWindow;

interface

uses
  System.Classes, FMX.Forms, FMX.Types, FMX.Controls,
  FMX.tyControls.Base, FMX.tyControls.AdvanceChart;

type
  TChartWindow = class(TForm)
    Chart: TTyAdvanceChart;
  end;

var
  MainWindow: TChartWindow;

implementation

{$R *.fmx}

end.
