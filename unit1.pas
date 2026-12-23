unit Unit1;  // MENU PRINCIPAL

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls;

type

  { TForm1 }

  TForm1 = class(TForm)
    Image1: TImage;
    Panel1: TPanel;
    Panel2: TPanel;
    Timer1: TTimer;
    procedure FormActivate(Sender: TObject);
    procedure Panel1Click(Sender: TObject);
    procedure Panel2Click(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
    MusiqueLancee: Boolean;
    procedure MusiqueAuHasard;
    procedure Image1MouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure Image1MouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
  public

  end;

var
  Form1: TForm1;


implementation

{$R *.lfm}

uses Types, BeloteCore, Unit2, Musique;

const
  // les boutons dessinés sur mainmenu.png
  NOUVEAU: TRect = (Left: 56; Top: 552; Right: 410; Bottom: 696);
  PRECEDENTE: TRect = (Left: 872; Top: 544; Right: 1232; Bottom: 698);
  // les musiques (facultatives) et leur durée en secondes
  MUSIQUES: array[1..3] of string = ('music1.wav', 'music2.wav', 'music3.wav');
  DUREES: array[1..3] of Integer = (168, 179, 96);

{ TForm1 }

procedure TForm1.FormActivate(Sender: TObject);
begin
  // les panneaux d'origine cachaient les boutons dessinés : on clique sur l'image
  Panel1.Visible := False;
  Panel2.Visible := False;
  Image1.OnMouseUp := @Image1MouseUp;
  Image1.OnMouseMove := @Image1MouseMove;
  if not MusiqueLancee then
  begin
    MusiqueLancee := True;
    MusiqueAuHasard;
  end;
end;

procedure TForm1.Image1MouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
begin
  if PtInRect(NOUVEAU, Point(X, Y)) or PtInRect(PRECEDENTE, Point(X, Y)) then
    Image1.Cursor := crHandPoint
  else
    Image1.Cursor := crDefault;
end;

procedure TForm1.Image1MouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if Button <> mbLeft then Exit;
  if PtInRect(NOUVEAU, Point(X, Y)) then Panel1Click(Self)
  else if PtInRect(PRECEDENTE, Point(X, Y)) then Panel2Click(Self);
end;

procedure TForm1.Panel1Click(Sender: TObject); // Nouvelle partie
begin
  NouvellePartie;
  Form2.Commencer(True);
  Form1.Hide;
  Form2.Show;
end;

procedure TForm1.Panel2Click(Sender: TObject); // Reprend la partie sauvegardée
begin
  if ChargerPartie then
  begin
    Form2.Commencer(False);
    Form1.Hide;
    Form2.Show;
  end
  else
    ShowMessage('Aucune partie en cours.');
end;

procedure TForm1.MusiqueAuHasard;
var
  dispo: array of Integer;
  i, n: Integer;
  dossier: string;
begin
  dossier := ExtractFilePath(Application.ExeName);
  SetLength(dispo, 0);
  for i := Low(MUSIQUES) to High(MUSIQUES) do
    if FileExists(dossier + MUSIQUES[i]) then
    begin
      SetLength(dispo, Length(dispo) + 1);
      dispo[High(dispo)] := i;
    end;
  if Length(dispo) = 0 then Exit;
  n := dispo[Random(Length(dispo))];
  JouerMusique(dossier + MUSIQUES[n]);
  // on change de musique à la fin de celle-ci
  Timer1.Enabled := False;
  Timer1.Interval := DUREES[n] * 1000 + 1000;
  Timer1.Enabled := True;
end;

procedure TForm1.Timer1Timer(Sender: TObject);
begin
  MusiqueAuHasard;
end;

end.
