with Fenestra.Width;

package body Fenestra.UTF8 is

   function B (S : String; I : Positive) return Natural is (Character'Pos (S (I)));

   procedure Decode (S : String; I : Positive; C : out Code_Point; Next : out Positive) is
      Lead : constant Natural := B (S, I);
      Len  : Natural;
      Min  : Natural;
      V    : Natural;
   begin
      C := Replacement;
      Next := I + 1;
      if Lead < 16#80# then
         C := Code_Point (Lead);
         return;
      elsif Lead in 16#C2# .. 16#DF# then
         Len := 2; V := Lead - 16#C0#; Min := 16#80#;
      elsif Lead in 16#E0# .. 16#EF# then
         Len := 3; V := Lead - 16#E0#; Min := 16#800#;
      elsif Lead in 16#F0# .. 16#F4# then
         Len := 4; V := Lead - 16#F0#; Min := 16#10000#;
      else
         return;
      end if;
      if I + Len - 1 > S'Last then
         return;
      end if;
      for K in 1 .. Len - 1 loop
         declare
            Cont : constant Natural := B (S, I + K);
         begin
            if Cont not in 16#80# .. 16#BF# then
               return;
            end if;
            V := V * 64 + (Cont - 16#80#);
         end;
      end loop;
      --  Overlong forms, surrogates and values past U+10FFFF are malformed.
      if V < Min or else V in 16#D800# .. 16#DFFF# or else V > 16#10FFFF# then
         return;
      end if;
      C := Code_Point (V);
      Next := I + Len;
   end Decode;

   function Encode (C : Code_Point) return String is
      V : constant Natural := Natural (C);
      function Ch (N : Natural) return Character is (Character'Val (N));
   begin
      if V < 16#80# then
         return [Ch (V)];
      elsif V < 16#800# then
         return [Ch (16#C0# + V / 64), Ch (16#80# + V mod 64)];
      elsif V < 16#10000# then
         return [Ch (16#E0# + V / 4096), Ch (16#80# + V / 64 mod 64), Ch (16#80# + V mod 64)];
      else
         return [Ch (16#F0# + V / 262144), Ch (16#80# + V / 4096 mod 64),
                 Ch (16#80# + V / 64 mod 64), Ch (16#80# + V mod 64)];
      end if;
   end Encode;

   function Width (S : String) return Natural is
      I : Positive := S'First;
      C : Code_Point;
      N : Natural := 0;
   begin
      while I <= S'Last loop
         Decode (S, I, C, I);
         N := N + Natural (Fenestra.Width.Of_Code (C));
      end loop;
      return N;
   end Width;

end Fenestra.UTF8;
