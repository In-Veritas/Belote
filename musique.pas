unit Musique;
{ Joue un fichier WAV en arrière-plan, sans paquet externe :
  sndPlaySound sous Windows, paplay ou aplay sous Linux. }
{$mode objfpc}{$H+}

interface

procedure JouerMusique(const fichier: string);
procedure ArreterMusique;

implementation

uses
  {$IFDEF WINDOWS} MMSystem, {$ELSE} Process, {$ENDIF} SysUtils;

{$IFDEF WINDOWS}
procedure JouerMusique(const fichier: string);
begin
  sndPlaySound(PChar(fichier), SND_ASYNC or SND_NODEFAULT);
end;

procedure ArreterMusique;
begin
  sndPlaySound(nil, 0);
end;
{$ELSE}
var
  Lecteur: TProcess = nil;

procedure ArreterMusique;
begin
  if Lecteur = nil then Exit;
  if Lecteur.Running then Lecteur.Terminate(0);
  FreeAndNil(Lecteur);
end;

procedure JouerMusique(const fichier: string);
var
  exe: string;
begin
  ArreterMusique;
  exe := ExeSearch('paplay', GetEnvironmentVariable('PATH'));
  if exe = '' then exe := ExeSearch('aplay', GetEnvironmentVariable('PATH'));
  if exe = '' then Exit;   // pas de lecteur : on joue sans musique
  Lecteur := TProcess.Create(nil);
  Lecteur.Executable := exe;
  Lecteur.Parameters.Add(fichier);
  Lecteur.Options := [poNoConsole];
  try
    Lecteur.Execute;
  except
    FreeAndNil(Lecteur);
  end;
end;
{$ENDIF}

finalization
  ArreterMusique;
end.
