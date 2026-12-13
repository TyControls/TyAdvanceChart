unit ugalleryindex;
{$IFDEF FPC}{$mode objfpc}{$H+}{$ENDIF}

{ Shared by the LCL, VCL and FMX example browsers. Each index entry is one
  example, even if playback reads dozens of files. Keep unavailable entries
  so the browser can explain the reason recorded by the harvester. }
interface

type
  TGalleryEntry = record
    Id: string;
    Title, TitleCN: string;
    Category: string;
    Reason: string;
    Ok: Boolean;
    { The page's own setOption sequence, empty for a single option: each
      step's file and the options it was set with, as JSON text ('' for a
      plain merge); the step the loop goes back to (-1: it stops at the end);
      the page's interval in ms (0: by hand only). }
    StepFiles, StepOpts: array of string;
    LoopTo, Interval: Integer;
    { the file the option is in: <id>.json, or <id>.json.gz for the three
      large ones shipped compressed }
    FileName: string;
    { the data is made by ugenerated.pas (index.json `generated`) }
    Generated: Boolean;
    { converted, but too large to ship (and the size, in MB, as the harvest
      wrote it); it draws on Baidu Map }
    TooBig, Bmap: Boolean;
    SizeText: string;
    { what the harvest could not carry ('canvas': a picture the page drew) }
    Lost: string;
  end;

  TGalleryEntries = array of TGalleryEntry;

function LoadGalleryIndex(const AFileName: string): TGalleryEntries;

implementation

uses Classes, SysUtils, fpjson, jsonparser;

{ An entry can list several comma-separated categories. Group by the first. }
function PrimaryCategory(const AText: string): string;
var p: Integer;
begin
  Result := Trim(AText);
  if (Result <> '') and (Result[1] in ['''', '"']) then
    Delete(Result, 1, 1);
  p := Pos(',', Result);
  if p > 0 then Result := Copy(Result, 1, p - 1);
  Result := Trim(Result);
  if (Result <> '') and (Result[Length(Result)] in ['''', '"']) then
    Delete(Result, Length(Result), 1);
end;

function LoadGalleryIndex(const AFileName: string): TGalleryEntries;
var
  Stream: TFileStream;
  root: TJSONData;
  arr, steps: TJSONArray;
  obj, seq: TJSONObject;
  i, k, n: Integer;
begin
  Result := nil;
  Stream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try
    root := GetJSON(Stream);
  finally
    Stream.Free;
  end;
  try
    if not (root is TJSONObject) then Exit;
    if not (TJSONObject(root).Find('entries') is TJSONArray) then Exit;
    arr := TJSONArray(TJSONObject(root).Find('entries'));
    SetLength(Result, arr.Count);
    n := 0;
    for i := 0 to arr.Count - 1 do
    begin
      if not (arr.Items[i] is TJSONObject) then Continue;
      obj := TJSONObject(arr.Items[i]);
      Result[n].Id := obj.Get('id', '');
      Result[n].Title := obj.Get('title', Result[n].Id);
      Result[n].TitleCN := obj.Get('titleCN', '');
      Result[n].Category := PrimaryCategory(obj.Get('category', ''));
      Result[n].Ok := obj.Get('ok', False);
      Result[n].Reason := obj.Get('reason', '');
      Result[n].LoopTo := -1;
      Result[n].FileName := obj.Get('file', Result[n].Id + '.json');
      Result[n].Generated := obj.Find('generated') is TJSONObject;
      Result[n].TooBig := obj.Get('tooBig', False);
      Result[n].Bmap := Pos('bmap', obj.Get('reason', '')) > 0;
      Result[n].SizeText := '';
      if Result[n].TooBig then
      begin
        k := Pos('but ', Result[n].Reason);
        if k > 0 then
          Result[n].SizeText := Trim(Copy(Result[n].Reason, k + 4,
            Pos(' MB', Result[n].Reason) - k - 4));
      end;
      Result[n].Lost := '';
      if obj.Find('lost') is TJSONArray then
        Result[n].Lost := TJSONArray(obj.Find('lost')).AsJSON;
      if obj.Find('sequence') is TJSONObject then
      begin
        seq := TJSONObject(obj.Find('sequence'));
        if seq.Find('steps') is TJSONArray then
        begin
          steps := TJSONArray(seq.Find('steps'));
          SetLength(Result[n].StepFiles, steps.Count);
          SetLength(Result[n].StepOpts, steps.Count);
          for k := 0 to steps.Count - 1 do
            if steps.Items[k] is TJSONObject then
            begin
              Result[n].StepFiles[k] := TJSONObject(steps.Items[k]).Get('file', '');
              if TJSONObject(steps.Items[k]).Find('opts') is TJSONObject then
                Result[n].StepOpts[k] := TJSONObject(steps.Items[k]).Find('opts').AsJSON;
            end;
          if seq.Find('loopTo') is TJSONNumber then
            Result[n].LoopTo := seq.Get('loopTo', -1);
          Result[n].Interval := seq.Get('interval', 0);
        end;
      end;
      Inc(n);
    end;
    SetLength(Result, n);
  finally
    root.Free;
  end;
end;

end.
