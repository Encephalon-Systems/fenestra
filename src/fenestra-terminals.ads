--  The real terminal: raw mode, the alternate screen, drawing frames by
--  their difference, and reading key events with a timeout. As ratatui's
--  Terminal with the crossterm backend, for Linux (termios and ioctl from
--  the C library, through Interfaces.C: no C code, no ncurses).
--
--     T : Terminal;
--     Enter (T);
--     loop
--        declare
--           Frame : Buffer (Width (T), Height (T));
--        begin
--           ... render widgets into Frame ...
--           Draw (T, Frame, Cursor => (True, X, Y));
--        end;
--        Next_Event (T, 100, E);   --  wait up to 100 ms
--        exit when ...;
--     end loop;
--     Leave (T);
--
--  Leave restores the terminal; call it on every way out, exceptions too.
with Fenestra.Buffers;  use Fenestra.Buffers;
with Fenestra.Geometry; use Fenestra.Geometry;
with Fenestra.Input;

private with Ada.Strings.Unbounded;
private with Interfaces.C;

package Fenestra.Terminals is

   type Terminal is limited private;

   --  Wheel_Keys asks the terminal to send the mouse wheel as Up and Down
   --  keys while the program is on the alternate screen (xterm's alternate
   --  scroll mode, 1007; terminals without it ignore the request). Without
   --  it the wheel does nothing a program can see. Text selection is not
   --  affected: no mouse reporting is turned on.
   procedure Enter (T : in out Terminal; Wheel_Keys : Boolean := False);
   procedure Leave (T : in out Terminal);

   --  The size at the last Enter, Draw or Next_Event.
   function Width (T : Terminal) return Coord;
   function Height (T : Terminal) return Coord;

   type Cursor_Place is record
      Visible : Boolean := False;
      X, Y    : Coord := 0;
   end record;

   --  Show Frame: only cells that differ from the last frame are written,
   --  unless the size changed. Frame must be Width (T) x Height (T).
   procedure Draw (T : in out Terminal; Frame : Buffer; Cursor : Cursor_Place := (others => <>));

   type Event_Kind is (None, Key_Press, Resize);

   type Event is record
      Kind : Event_Kind := None;
      K    : Fenestra.Input.Key;
   end record;

   --  The next event, waiting up to Timeout_Ms (rounded up to 100 ms
   --  steps); None if nothing came. A changed size is a Resize.
   procedure Next_Event (T : in out Terminal; Timeout_Ms : Natural; E : out Event);

private

   --  struct termios on Linux/glibc: 60 bytes; c_cc at offset 17, with
   --  VTIME at c_cc[5] and VMIN at c_cc[6]. Only cfmakeraw touches the flags.
   type Termios_Raw is array (0 .. 59) of Interfaces.C.unsigned_char
     with Convention => C, Alignment => 4;

   type Buffer_Access is access Buffer;

   type Terminal is limited record
      Saved    : Termios_Raw := [others => 0];
      Active   : Boolean := False;
      Wheel    : Boolean := False;   --  alternate scroll mode was set
      W, H     : Coord := 80;
      Previous : Buffer_Access;
      Cursor   : Cursor_Place;   --  where the last Draw left it
      Pending  : Ada.Strings.Unbounded.Unbounded_String;
   end record;

end Fenestra.Terminals;
