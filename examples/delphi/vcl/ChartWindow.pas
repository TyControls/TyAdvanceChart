unit ChartWindow;

interface

uses
  System.Classes, Vcl.Controls, Vcl.Forms,
  Vcl.tyControls.Base, Vcl.tyControls.AdvanceChart;

type
  TChartWindow = class(TForm)
    Chart: TTyAdvanceChart;
  end;

var
  MainWindow: TChartWindow;

implementation

{$R *.dfm}

end.
