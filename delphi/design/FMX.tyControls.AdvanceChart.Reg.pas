unit FMX.tyControls.AdvanceChart.Reg;

interface

procedure Register;

implementation

uses
  System.Classes, System.SysUtils, System.UITypes, Winapi.Messages,
  Vcl.Forms, Vcl.Controls, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Dialogs,
  DesignIntf, DesignEditors, tyControls.AdvanceChart.Diagnose,
  FMX.tyControls.AdvanceChart;

{$R tyAdvanceChart.dcr}
{$I tyControls.AdvanceChart.OptionEditor.inc}
{$I tyControls.AdvanceChart.Reg.inc}

end.
