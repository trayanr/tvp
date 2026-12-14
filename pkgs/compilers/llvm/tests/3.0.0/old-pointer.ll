; Exercise GHC7.4's original pointer-first load/GEP dialect, not modern IR.
target triple = "x86_64-unknown-linux-gnu"
@answer = internal global i32 42
@message = private constant [3 x i8] c"42\00"
declare i32 @abs(i32)
declare i32 @puts(i8*)

define i32 @main() {
entry:
  %loaded = load i32* @answer
  %absolute = call i32 @abs(i32 -42)
  %same = icmp eq i32 %loaded, %absolute
  %text = getelementptr [3 x i8]* @message, i32 0, i32 0
  %printed = call i32 @puts(i8* %text)
  %result = select i1 %same, i32 0, i32 1
  ret i32 %result
}
