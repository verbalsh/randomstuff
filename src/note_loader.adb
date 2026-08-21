with Ada.Directories;
with Ada.Strings.Unbounded;
with Ada.Strings.Unbounded.Text_IO;
with Ada.Text_IO;

package body Note_Loader is

   use Ada.Strings.Unbounded;
   use Ada.Strings.Unbounded.Text_IO;
   use Ada.Text_IO;

   function Note_File_Path (File_Name : String) return String is
   begin
      return Ada.Directories.Base_Name (File_Name) & ".ntf";
   end Note_File_Path;

   function Load_Note (File_Name : String) return Unbounded_String is
      Note_Path : constant String := Note_File_Path (File_Name);
      File      : File_Type;
      Line      : Unbounded_String;
      Result    : Unbounded_String := Null_Unbounded_String;
   begin
      if not Ada.Directories.Exists (Note_Path) then
         return To_Unbounded_String ("(no note file: " & Note_Path & ")");
      end if;

      Open (File, In_File, Note_Path);

      while not End_Of_File (File) loop
         Get_Line (File, Line);

         if Length (Result) > 0 then
            Append (Result, ASCII.LF);
         end if;

         Append (Result, To_String (Line));
      end loop;

      Close (File);
      return Result;
   exception
      when others =>
         if Is_Open (File) then
            Close (File);
         end if;
         return To_Unbounded_String ("(error reading " & Note_Path & ")");
   end Load_Note;

end Note_Loader;
