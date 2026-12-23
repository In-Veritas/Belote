unit Unit7;  // RÈGLES DU JEU

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls;

type

  { TForm7 }

  TForm7 = class(TForm)
    Image1: TImage;
    Memo1: TMemo;
  private

  public
    procedure DoShow; override;
  end;

var
  Form7: TForm7;

implementation

{$R *.lfm}

uses Regles;

{ TForm7 }

procedure TForm7.DoShow;
begin
  inherited DoShow;
  Memo1.ReadOnly := True;
  Memo1.WordWrap := True;
  Memo1.ScrollBars := ssAutoVertical;
  Memo1.Lines.Text := StringReplace(TEXTE_REGLES, #10, LineEnding, [rfReplaceAll]);
  Memo1.SelStart := 0;
end;

end.
