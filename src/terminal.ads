-- Terminal control for a full-screen text UI (POSIX / ANSI).
with Interfaces.C;

package Terminal is

   procedure Setup;
   procedure Restore;

   function Rows return Positive;
   function Cols return Positive;

   procedure Clear_Screen;
   procedure Hide_Cursor;
   procedure Show_Cursor;
   procedure Move_Cursor (Row, Col : Positive);
   procedure Set_Reverse_Video (On : Boolean);
   procedure Draw_Horizontal_Rule (Row : Positive);

   function Get_Key return Character;

private

   function Stdin_Fd return Interfaces.C.int;

end Terminal;
