--  Fenestra: a terminal user-interface library in Ada, modelled on
--  ratatui. Immediate mode: each frame, widgets render into a Buffer of
--  cells; the Terminal writes only the cells that changed since the last
--  frame.
--
--  Fenestra.Geometry      rectangles (SPARK, proved)
--  Fenestra.Width         a character's display width (SPARK, proved),
--                         from unicode-width's table
--  Fenestra.UTF8          decoding and encoding
--  Fenestra.Texts         styled spans and lines
--  Fenestra.Buffers       the cell grid, and the diff between two frames
--  Fenestra.Layout        splitting an area by constraints
--  Fenestra.Widgets       Block, Paragraph, Clear, List, Text_Input
--  Fenestra.Input         escape sequences to key events
--  Fenestra.Terminals     raw mode, alternate screen, drawing, events
package Fenestra with Pure is

   type Color_Kind is (Reset, Indexed, RGB);
   type Byte is range 0 .. 255;

   type Color (Kind : Color_Kind := Reset) is record
      case Kind is
         when Reset   => null;
         when Indexed => Index : Byte;
         when RGB     => R, G, B : Byte;
      end case;
   end record;

   Default : constant Color := (Kind => Reset);

   function Rgb (R, G, B : Byte) return Color is ((RGB, R, G, B));

   --  The sixteen standard colours by their xterm index.
   Black   : constant Color := (Indexed, 0);
   Red     : constant Color := (Indexed, 1);
   Green   : constant Color := (Indexed, 2);
   Yellow  : constant Color := (Indexed, 3);
   Blue    : constant Color := (Indexed, 4);
   Magenta : constant Color := (Indexed, 5);
   Cyan    : constant Color := (Indexed, 6);
   Gray    : constant Color := (Indexed, 7);
   White   : constant Color := (Indexed, 15);

   type Style is record
      Fg, Bg    : Color := Default;
      Bold      : Boolean := False;
      Dim       : Boolean := False;
      Italic    : Boolean := False;
      Underline : Boolean := False;
      Reversed  : Boolean := False;
   end record;

   Plain : constant Style := (others => <>);

   --  Over laid on Under: Over's colours where it sets them, and the
   --  modifiers of both (ratatui's Style::patch).
   function Patch (Under, Over : Style) return Style is
     ((Fg        => (if Over.Fg.Kind = Reset then Under.Fg else Over.Fg),
       Bg        => (if Over.Bg.Kind = Reset then Under.Bg else Over.Bg),
       Bold      => Under.Bold or Over.Bold,
       Dim       => Under.Dim or Over.Dim,
       Italic    => Under.Italic or Over.Italic,
       Underline => Under.Underline or Over.Underline,
       Reversed  => Under.Reversed or Over.Reversed));

   type Alignment is (Left, Center, Right);

end Fenestra;
