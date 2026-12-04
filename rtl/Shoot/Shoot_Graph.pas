(* ===================================================================== *)
(* === G850 Graphics run-time library (Slim for Shoot) ================= *)
(* ===================================================================== *)

{$l Shoot_Graph.asm}

const
  ScreenWidthPixels  = 144;
  ScreenHeightPixels = 48;

type
  TColor = (clWhite, clBlack);
  TPattern = array [0..7] of Byte;

procedure Draw(X1, Y1, X2, Y2: Byte; Color: TColor); register; external 'g850_draw';
procedure FillBox(X1, Y1, X2, Y2: Byte; Color: TColor); register; external 'g850_fillbox';
procedure FillScreen(Color: TColor); register; external 'g850_fillscreen';
procedure Plot(x, y: byte; mode: TColor); register; external 'g850_plot';
procedure PutSprite(X, Y: Byte; UseMask: Boolean); register; external 'g850_putsprite';
procedure RepaintLCD; external 'g850_repaintlcd';
procedure SetPatternAddr(adr: Integer); register; external 'g850_set_pattern_addr';
procedure UpdateLCD(X1, Y1, X2, Y2: Byte); register; external 'g850_updatelcd';