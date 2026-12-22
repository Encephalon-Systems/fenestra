with Fenestra.UTF8;
with Fenestra.Width;
with Fenestra.Width_Table; use Fenestra.Width_Table;

package body Fenestra.Texts is

   function To_Line (S : String; St : Fenestra.Style := Plain; Align : Alignment := Left) return Line is
     (To_Line (Raw (S, St), Align));

   function To_Line (Sp : Span; Align : Alignment := Left) return Line is
      L : Line := (Spans => <>, Align => Align);
   begin
      L.Spans.Append (Sp);
      return L;
   end To_Line;

   procedure Append (L : in out Line; Sp : Span) is
   begin
      L.Spans.Append (Sp);
   end Append;

   function Width (L : Line) return Natural is
      N : Natural := 0;
   begin
      for Sp of L.Spans loop
         N := N + UTF8.Width (To_String (Sp.Content));
      end loop;
      return N;
   end Width;

   function To_Text (S : String; St : Fenestra.Style := Plain) return Text is
      T     : Text;
      Start : Positive := S'First;
   begin
      for I in S'Range loop
         if S (I) = ASCII.LF then
            T.Append (To_Line (S (Start .. I - 1), St));
            Start := I + 1;
         end if;
      end loop;
      T.Append (To_Line (S (Start .. S'Last), St));
      return T;
   end To_Text;

   --  A character with its style and width: the unit of wrapping.
   type Unit is record
      Bytes : String (1 .. 4);
      Len   : Natural;
      W     : Natural;
      Style : Fenestra.Style;
   end record;

   package Unit_Vectors is new Ada.Containers.Vectors (Positive, Unit);

   function Units (L : Line) return Unit_Vectors.Vector is
      U : Unit_Vectors.Vector;
   begin
      for Sp of L.Spans loop
         declare
            S    : constant String := To_String (Sp.Content);
            I    : Positive := S'First;
            Next : Positive;
            C    : Code_Point;
         begin
            while I <= S'Last loop
               UTF8.Decode (S, I, C, Next);
               declare
                  E : constant String := UTF8.Encode (C);
                  X : Unit := (Bytes => [others => ' '], Len => E'Length,
                               W => Natural (Fenestra.Width.Of_Code (C)), Style => Sp.Style);
               begin
                  X.Bytes (1 .. E'Length) := E;
                  U.Append (X);
               end;
               I := Next;
            end loop;
         end;
      end loop;
      return U;
   end Units;

   --  Units back into spans, joining neighbours of one style.
   function To_Line (U : Unit_Vectors.Vector; Align : Alignment) return Line is
      L : Line := (Spans => <>, Align => Align);
   begin
      for X of U loop
         if not L.Spans.Is_Empty and then L.Spans.Last_Element.Style = X.Style then
            declare
               Last : Span := L.Spans.Last_Element;
            begin
               Ada.Strings.Unbounded.Append (Last.Content, X.Bytes (1 .. X.Len));
               L.Spans.Replace_Element (L.Spans.Last_Index, Last);
            end;
         else
            L.Spans.Append (Span'(To_Unbounded_String (X.Bytes (1 .. X.Len)), X.Style));
         end if;
      end loop;
      return L;
   end To_Line;

   function Is_Space (X : Unit) return Boolean is (X.Len = 1 and then X.Bytes (1) = ' ');

   function Wrap (T : Text; Width : Positive) return Text is
      Result : Text;
   begin
      for L of T loop
         declare
            U       : constant Unit_Vectors.Vector := Units (L);
            Cur     : Unit_Vectors.Vector;
            Cur_W   : Natural := 0;
            Gap     : Unit_Vectors.Vector;   --  spaces since the last word
            Gap_W   : Natural := 0;
            I       : Positive := 1;
            Emitted : Boolean := False;

            procedure Emit is
            begin
               Result.Append (To_Line (Cur, L.Align));
               Cur.Clear;
               Cur_W := 0;
               Emitted := True;
            end Emit;
         begin
            while I <= Natural (U.Length) loop
               if Is_Space (U (I)) then
                  Gap.Append (U (I));
                  Gap_W := Gap_W + U (I).W;
                  I := I + 1;
               else
                  --  The next word: units up to a space.
                  declare
                     J      : Positive := I;
                     Word_W : Natural := 0;
                  begin
                     while J <= Natural (U.Length) and then not Is_Space (U (J)) loop
                        Word_W := Word_W + U (J).W;
                        J := J + 1;
                     end loop;
                     if Cur_W > 0 and then Cur_W + Gap_W + Word_W > Width then
                        Emit;   --  the gap is dropped at the break
                     elsif Cur_W > 0 or else not Emitted then
                        --  Keep inner spaces, and a first line's leading ones.
                        for G of Gap loop
                           if Cur_W + G.W <= Width then
                              Cur.Append (G);
                              Cur_W := Cur_W + G.W;
                           end if;
                        end loop;
                     end if;
                     Gap.Clear;
                     Gap_W := 0;
                     for K in I .. J - 1 loop
                        if Cur_W + U (K).W > Width and then Cur_W > 0 then
                           Emit;   --  a word wider than the line breaks inside
                        end if;
                        Cur.Append (U (K));
                        Cur_W := Cur_W + U (K).W;
                     end loop;
                     I := J;
                  end;
               end if;
            end loop;
            if Cur_W > 0 or else not Emitted then
               Emit;
            end if;
         end;
      end loop;
      return Result;
   end Wrap;

end Fenestra.Texts;
