with Ada.Strings.Fixed;
with Ada.Unchecked_Deallocation;
with Interfaces.C; use Interfaces.C;
with System;

package body Fenestra.Terminals is

   use Ada.Strings.Unbounded;

   ESC : constant Character := Character'Val (27);

   ------------------------------------------------------ the C library

   function Tcgetattr (Fd : int; T : System.Address) return int
     with Import, Convention => C, External_Name => "tcgetattr";
   function Tcsetattr (Fd : int; Action : int; T : System.Address) return int
     with Import, Convention => C, External_Name => "tcsetattr";
   procedure Cfmakeraw (T : System.Address)
     with Import, Convention => C, External_Name => "cfmakeraw";
   function C_Read (Fd : int; Buf : System.Address; N : size_t) return long
     with Import, Convention => C, External_Name => "read";
   function C_Write (Fd : int; Buf : System.Address; N : size_t) return long
     with Import, Convention => C, External_Name => "write";
   function Ioctl (Fd : int; Request : unsigned_long; Arg : System.Address) return int
     with Import, Convention => C_Variadic_2, External_Name => "ioctl";

   TCSAFLUSH  : constant int := 2;
   TIOCGWINSZ : constant unsigned_long := 16#5413#;
   C_CC       : constant := 17;
   VTIME      : constant := 5;
   VMIN       : constant := 6;

   type Winsize is record
      Rows, Cols, X_Pixels, Y_Pixels : unsigned_short;
   end record with Convention => C;

   procedure Free is new Ada.Unchecked_Deallocation (Buffer, Buffer_Access);

   procedure Put (S : String) is
      Done : Natural := 0;
   begin
      while Done < S'Length loop
         declare
            N : constant long :=
              C_Write (1, S (S'First + Done)'Address, size_t (S'Length - Done));
         begin
            exit when N <= 0;
            Done := Done + Natural (N);
         end;
      end loop;
   end Put;

   function Img (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (Natural'Image (N), Ada.Strings.Left));

   procedure Query_Size (T : in out Terminal) is
      W : aliased Winsize := (others => 0);
   begin
      if Ioctl (1, TIOCGWINSZ, W'Address) = 0 and then W.Cols > 0 and then W.Rows > 0 then
         T.W := Natural'Min (Natural (W.Cols), Max_Extent);
         T.H := Natural'Min (Natural (W.Rows), Max_Extent);
      end if;
   end Query_Size;

   function Width (T : Terminal) return Coord is (T.W);
   function Height (T : Terminal) return Coord is (T.H);

   procedure Enter (T : in out Terminal; Wheel_Keys : Boolean := False) is
      Raw : aliased Termios_Raw;
   begin
      if Tcgetattr (0, T.Saved'Address) /= 0 then
         raise Program_Error with "Fenestra: standard input is not a terminal";
      end if;
      Raw := T.Saved;
      Cfmakeraw (Raw'Address);
      Raw (C_CC + VMIN) := 0;    --  read returns what is there ...
      Raw (C_CC + VTIME) := 1;   --  ... after at most 0.1 s
      if Tcsetattr (0, TCSAFLUSH, Raw'Address) /= 0 then
         raise Program_Error with "Fenestra: cannot set raw mode";
      end if;
      T.Active := True;
      Query_Size (T);
      --  Alternate screen, hidden cursor, cleared.
      Put (ESC & "[?1049h" & ESC & "[?25l" & ESC & "[2J");
      T.Wheel := Wheel_Keys;
      if Wheel_Keys then
         Put (ESC & "[?1007h");
      end if;
   end Enter;

   procedure Leave (T : in out Terminal) is
   begin
      if not T.Active then
         return;
      end if;
      if T.Wheel then
         Put (ESC & "[?1007l");
         T.Wheel := False;
      end if;
      Put (ESC & "[0m" & ESC & "[?25h" & ESC & "[?1049l");
      if Tcsetattr (0, TCSAFLUSH, T.Saved'Address) /= 0 then
         null;   --  nothing more can be done
      end if;
      T.Active := False;
      Free (T.Previous);
   end Leave;

   procedure Draw (T : in out Terminal; Frame : Buffer; Cursor : Cursor_Place := (others => <>)) is
   begin
      if T.Previous = null
        or else T.Previous.Width /= Frame.Width
        or else T.Previous.Height /= Frame.Height
      then
         --  First frame, or a new size: everything is written.
         Free (T.Previous);
         T.Previous := new Buffer (Frame.Width, Frame.Height);
         Put (ESC & "[0m" & ESC & "[2J");
         T.Cursor := (Visible => False, X => Coord'Last, Y => Coord'Last);
         for C of T.Previous.Cells loop
            C.Symbol (1) := Character'Val (0);   --  differs from every real cell
         end loop;
      end if;
      declare
         D : constant String := Diff (T.Previous.all, Frame);
      begin
         --  An unchanged frame with the cursor where it was writes nothing.
         if D'Length = 0 and then Cursor = T.Cursor then
            return;
         end if;
         Put (ESC & "[?25l" & D);
      end;
      T.Previous.all := Frame;
      T.Cursor := Cursor;
      if Cursor.Visible then
         Put (ESC & "[" & Img (Cursor.Y + 1) & ";" & Img (Cursor.X + 1) & "H" & ESC & "[?25h");
      end if;
   end Draw;

   procedure Next_Event (T : in out Terminal; Timeout_Ms : Natural; E : out Event) is
      Waited : Natural := 0;
      Buf    : aliased String (1 .. 256);
   begin
      E := (others => <>);
      loop
         --  Bytes already read take priority.
         if Length (T.Pending) > 0 then
            declare
               P      : constant String := To_String (T.Pending);
               Used   : Natural;
               Result : Fenestra.Input.Parse_Result;
            begin
               Fenestra.Input.Parse (P, E.K, Used, Result);
               case Result is
                  when Fenestra.Input.Parsed =>
                     T.Pending := To_Unbounded_String (P (P'First + Used .. P'Last));
                     E.Kind := Key_Press;
                     return;
                  when Fenestra.Input.Unknown =>
                     T.Pending := To_Unbounded_String (P (P'First + Natural'Max (Used, 1) .. P'Last));
                  when Fenestra.Input.Incomplete =>
                     null;   --  read more below
               end case;
            end;
         end if;
         declare
            Old_W : constant Coord := T.W;
            Old_H : constant Coord := T.H;
            N     : constant long := C_Read (0, Buf'Address, Buf'Length);
         begin
            Query_Size (T);
            if T.W /= Old_W or else T.H /= Old_H then
               E.Kind := Resize;
               return;
            end if;
            if N > 0 then
               Append (T.Pending, Buf (1 .. Natural (N)));
            elsif Length (T.Pending) > 0 then
               --  Nothing more came: an incomplete sequence was a lone
               --  Esc (and the rest, if any, is read as keys after it).
               if Element (T.Pending, 1) = ESC then
                  T.Pending := Unbounded_Slice (T.Pending, 2, Length (T.Pending));
                  E := (Kind => Key_Press, K => (Code => Fenestra.Input.Esc, others => <>));
                  return;
               end if;
               T.Pending := Null_Unbounded_String;
            else
               Waited := Waited + 100;
               exit when Waited >= Timeout_Ms;
            end if;
         end;
      end loop;
   end Next_Event;

end Fenestra.Terminals;
