object MainWindow: TChartWindow
  Caption = 'TyAdvanceChart  /  Vcl'
  ClientHeight = 504
  ClientWidth = 896
  Position = poScreenCenter
  PixelsPerInch = 96
  object Chart: TTyAdvanceChart
    Left = 0
    Top = 0
    Width = 896
    Height = 504
    Align = alClient
    Option =
      '{"animation":false,"color":["#127D78","#EB8555"],"title":{"text":"Monthly orders","subte' +
      'xt":"Online and in-store  /  Sample data","left":"5%","top":22,"textStyle":{"fontSize":2' +
      '3},"subtextStyle":{"fontSize":13}},"legend":{"data":["Online","In store"],"right":"6%","' +
      'top":30,"itemGap":20},"tooltip":{"trigger":"axis","axisPointer":{"type":"shadow"}},"grid' +
      '":{"top":114,"left":68,"right":38,"bottom":54},"xAxis":{"type":"category","data":["Jan",' +
      '"Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"],"axisTick":{"show":fa' +
      'lse}},"yAxis":{"type":"value","splitLine":{"lineStyle":{"type":"dashed"}}},"series":[{"n' +
      'ame":"Online","type":"bar","barWidth":"48%","itemStyle":{"borderRadius":[5,5,0,0]},"data' +
      '":[112,147,136,174,183,158,198,216,193,225,247,266]},{"name":"In store","type":"line","s' +
      'mooth":true,"lineStyle":{"width":3},"symbol":"circle","symbolSize":8,"data":[87,118,99,1' +
      '04,143,125,158,132,172,188,157,202]}]}'
  end
end
