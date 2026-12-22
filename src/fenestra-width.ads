--  How many terminal cells a character occupies: 0 (combining marks,
--  controls), 1, 2 (CJK, most emoji) or, for one Khmer sign, 3, exactly as unicode-width 0.2.3
--  says (Fenestra.Width_Table is generated from it). SPARK: the binary
--  search is proved in bounds.
with Fenestra.Width_Table; use Fenestra.Width_Table;

package Fenestra.Width with SPARK_Mode, Pure is

   function Of_Code (C : Code_Point) return Cell_Width;

end Fenestra.Width;
