; LLVM7.1's typed-load dialect and GHC-style integer/pointer casts.
@answer = internal global i32 42, align 4
declare i32 @abs(i32)
define i32 @main() {
entry:
  %address = ptrtoint i32* @answer to i64
  %pointer = inttoptr i64 %address to i32*
  %value = load i32, i32* %pointer, align 4
  %negative = sub i32 0, %value
  %positive = call i32 @abs(i32 %negative)
  ret i32 %positive
}
