program tyadvchart_gallery;
{$IFDEF FPC}{$mode delphi}{$H+}{$ELSE}{$APPTYPE CONSOLE}{$ENDIF}
{ Same complete charts for the three native hosts. Writes width, height,
  then 4-byte BGRA pixels, top row first. Input, output and token list
  come from the test driver. }
uses
  {$IFDEF FPC}Interfaces, Forms, tyControls.Controller, tyControls.AdvanceChart,
  {$ELSE}
    {$IFDEF TY_FMX}FMX.Forms, FMX.tyControls.Controller, FMX.tyControls.AdvanceChart,
    {$ELSE}Vcl.Forms, Vcl.tyControls.Controller, Vcl.tyControls.AdvanceChart,
    {$ENDIF}
  {$ENDIF}
  Classes, SysUtils, tyControls.Bitmap, tyControls.BuiltinThemes, tyControls.Painter,
  tyControls.AdvanceChart.Progressive;

procedure WritePixels(const Name: string; B: TTyBitmap);
var
  OutFile: TFileStream;
  W, H, Y: Integer;
begin
  W := B.Width;
  H := B.Height;
  OutFile := TFileStream.Create(Name, fmCreate);
  try
    OutFile.WriteBuffer(W, 4);
    OutFile.WriteBuffer(H, 4);
    for Y := 0 to H-1 do OutFile.WriteBuffer(B.ScanLine[Y]^, W*4);
  finally
    OutFile.Free;
  end;
end;

function ReadOption(const Name: string): string;
var F: TFileStream; S: UTF8String;
begin
  F := TFileStream.Create(Name, fmOpenRead or fmShareDenyNone);
  try
    SetLength(S, F.Size);
    if Length(S) > 0 then F.ReadBuffer(S[1], Length(S));
    {$IFDEF FPC}Result := S;{$ELSE}Result := UTF8ToString(S);{$ENDIF}
  finally
    F.Free;
  end;
end;

procedure Run;
const
  Modes: array[0..1] of string = ('light', 'dark');
var
  C: TTyAdvanceChart;
  Form: TForm;
  B: TTyBitmap;
  Tokens: TStringList;
  Mode, I, J: Integer;
  D, Name, Option: string;
  Start: Double;
begin
  D := IncludeTrailingPathDelimiter(ParamStr(2));
  TyRegisterBuiltinThemes;
  TyDefaultController.ThemeName := 'default';
  WriteLn('font ', TyFallbackFontName);
  Form := TForm.CreateNew(nil);
  try
    C := TTyAdvanceChart.Create(Form);
    C.Parent := Form;
    C.SetBounds(0, 0, 640, 400);
    Tokens := TStringList.Create;
    try
      Tokens.LoadFromFile(D + 'tokens.txt');
      for Mode := 0 to 1 do
      begin
        TyDefaultController.Mode := Modes[Mode];
        for J := 0 to Tokens.Count-1 do
          WriteLn('token ', Modes[Mode], ' ', Tokens[J], ' ', TyDefaultController.Model.ResolveToken(Tokens[J]));
        for I := 3 to ParamCount do
        begin
          Name := ParamStr(I);
          Option := ReadOption(IncludeTrailingPathDelimiter(ParamStr(1)) + Name + '.json');
          C.SetOption(Option, True);
          if C.OptionError <> '' then raise Exception.Create(Name + ' ' + C.OptionError);
          B := C.RenderToBitmap('{"pixelRatio":1}');
          try
            WritePixels(D + Name + '-' + Modes[Mode] + '.bgra', B);
          finally
            B.Free;
          end;
          if Mode = 0 then
          begin
            Start := TyProgNowMs;
            for J := 1 to 3 do
            begin
              C.SetOption(Option, True);
              B := C.RenderToBitmap('{"pixelRatio":1}');
              B.Free;
            end;
            WriteLn('time ', Name, ' ', (TyProgNowMs - Start):0:3);
          end;
        end;
      end;
    finally
      Tokens.Free;
    end;
  finally
    Form.Free;
  end;
end;

begin
  try
    Application.Initialize;
    Run;
    WriteLn('GALLERY OK');
  except
    on E: Exception do
    begin
      WriteLn(E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
