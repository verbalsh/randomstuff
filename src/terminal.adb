with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Text_IO;
with Interfaces.C;

package body Terminal is

   use Ada.Strings;
   use Ada.Strings.Fixed;
   use type Interfaces.Unsigned_16;
   use type Interfaces.Unsigned_32;

   Termios_Size : constant := 128;
   type Termios_Buffer is array (0 .. Termios_Size - 1) of aliased Interfaces.Unsigned_8;

   type Win_Size is record
      ws_row    : Interfaces.Unsigned_16;
      ws_col    : Interfaces.Unsigned_16;
      ws_xpixel : Interfaces.Unsigned_16;
      ws_ypixel : Interfaces.Unsigned_16;
   end record;

   Old_Termios : aliased Termios_Buffer;
   Termios_Saved : Boolean := False;

   function Stdin_Fd return Interfaces.C.int is
   begin
      return 0;
   end Stdin_Fd;

   function Tcgetattr
     (Fd : Interfaces.C.int; Term : access Termios_Buffer) return Interfaces.C.int;
   pragma Import (C, Tcgetattr, "tcgetattr");

   function Tcsetattr
     (Fd               : Interfaces.C.int;
      Optional_Actions : Interfaces.C.int;
      Term             : access Termios_Buffer)
      return Interfaces.C.int;
   pragma Import (C, Tcsetattr, "tcsetattr");

   function Ioctl
     (Fd : Interfaces.C.int; Request : Interfaces.C.int; Arg : access Win_Size)
      return Interfaces.C.int;
   pragma Import (C, Ioctl, "ioctl");

   TCSANOW    : constant := 0;
   TIOCGWINSZ : constant := 16#5413#;

   L_Flag_Offset : constant := 12;
   ICANON        : constant := 2;
   ECHO          : constant := 8;

   Default_Rows : constant := 24;
   Default_Cols : constant := 80;

   Cached_Rows : Positive := Default_Rows;
   Cached_Cols : Positive := Default_Cols;

   function Get_L_Flag (Buffer : Termios_Buffer) return Interfaces.Unsigned_32 is
      Base : constant := L_Flag_Offset;
   begin
      return
        Interfaces.Unsigned_32 (Buffer (Base))
        + Interfaces.Unsigned_32 (Buffer (Base + 1)) * 256
        + Interfaces.Unsigned_32 (Buffer (Base + 2)) * 65_536
        + Interfaces.Unsigned_32 (Buffer (Base + 3)) * 16#01000000#;
   end Get_L_Flag;

   procedure Set_L_Flag (Buffer : in out Termios_Buffer; Value : Interfaces.Unsigned_32) is
      Base : constant := L_Flag_Offset;
      Word : Interfaces.Unsigned_32 := Value;
   begin
      Buffer (Base) := Interfaces.Unsigned_8 (Word and 16#00_FF#);
      Word := Word / 256;
      Buffer (Base + 1) := Interfaces.Unsigned_8 (Word and 16#00_FF#);
      Word := Word / 256;
      Buffer (Base + 2) := Interfaces.Unsigned_8 (Word and 16#00_FF#);
      Word := Word / 256;
      Buffer (Base + 3) := Interfaces.Unsigned_8 (Word and 16#00_FF#);
   end Set_L_Flag;

   procedure Refresh_Size is
      Size   : aliased Win_Size;
      Result : Interfaces.C.int;
   begin
      Size.ws_row := 0;
      Size.ws_col := 0;
      Result := Ioctl (Stdin_Fd, TIOCGWINSZ, Size'Access);

      if Integer (Result) = 0
        and then Size.ws_row > 0
        and then Size.ws_col > 0
      then
         Cached_Rows := Positive (Size.ws_row);
         Cached_Cols := Positive (Size.ws_col);
      end if;
   end Refresh_Size;

   procedure Setup is
      Result : Interfaces.C.int;
   begin
      Refresh_Size;

      if Integer (Tcgetattr (Stdin_Fd, Old_Termios'Access)) /= 0 then
         raise Program_Error with
           "file_browser requires an interactive terminal (stdin must be a TTY)";
      end if;

      declare
         New_Termios : aliased Termios_Buffer := Old_Termios;
         L_Flag      : Interfaces.Unsigned_32 := Get_L_Flag (New_Termios);
      begin
         L_Flag := L_Flag and not Interfaces.Unsigned_32 (ICANON);
         L_Flag := L_Flag and not Interfaces.Unsigned_32 (ECHO);
         Set_L_Flag (New_Termios, L_Flag);

         Result := Tcsetattr (Stdin_Fd, TCSANOW, New_Termios'Access);
         if Integer (Result) /= 0 then
            raise Program_Error with "tcsetattr failed";
         end if;
      end;

      Termios_Saved := True;
   end Setup;

   procedure Restore is
      Result : Interfaces.C.int;
   begin
      if Termios_Saved then
         Result := Tcsetattr (Stdin_Fd, TCSANOW, Old_Termios'Access);
         Termios_Saved := False;
         if Integer (Result) /= 0 then
            raise Program_Error with "tcsetattr restore failed";
         end if;
      end if;
   end Restore;

   function Rows return Positive is
   begin
      Refresh_Size;
      return Cached_Rows;
   end Rows;

   function Cols return Positive is
   begin
      Refresh_Size;
      return Cached_Cols;
   end Cols;

   procedure Clear_Screen is
   begin
      Ada.Text_IO.Put (ASCII.ESC & "[2J");
      Ada.Text_IO.Flush;
   end Clear_Screen;

   procedure Hide_Cursor is
   begin
      Ada.Text_IO.Put (ASCII.ESC & "[?25l");
      Ada.Text_IO.Flush;
   end Hide_Cursor;

   procedure Show_Cursor is
   begin
      Ada.Text_IO.Put (ASCII.ESC & "[?25h");
      Ada.Text_IO.Flush;
   end Show_Cursor;

   function Image_Trim (Value : Positive) return String is
      Image : constant String := Positive'Image (Value);
   begin
      return Trim (Image, Left);
   end Image_Trim;

   procedure Move_Cursor (Row, Col : Positive) is
   begin
      Ada.Text_IO.Put
        (ASCII.ESC & "[" & Image_Trim (Row) & ";" & Image_Trim (Col) & "H");
      Ada.Text_IO.Flush;
   end Move_Cursor;

   procedure Set_Reverse_Video (On : Boolean) is
   begin
      if On then
         Ada.Text_IO.Put (ASCII.ESC & "[7m");
      else
         Ada.Text_IO.Put (ASCII.ESC & "[0m");
      end if;
      Ada.Text_IO.Flush;
   end Set_Reverse_Video;

   procedure Draw_Horizontal_Rule (Row : Positive) is
      Width : Integer := Integer (Cols);
   begin
      Move_Cursor (Row, 1);

      for I in 1 .. Width loop
         Ada.Text_IO.Put ("-");
      end loop;

      Ada.Text_IO.Flush;
   end Draw_Horizontal_Rule;

   function Get_Key return Character is
      C : Character;
   begin
      Ada.Text_IO.Get (C);
      return C;
   end Get_Key;

end Terminal;
