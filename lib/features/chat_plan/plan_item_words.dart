/// A bring item's name inside a sentence (V2BringFromChat: "Add chips",
/// "You'll show as bringing chips"; V2ChatMadeLines: "You added chips to
/// the bring list"): its first letter in lower case, as the boards write
/// it, unless its first word is all capitals ("BBQ sauce" stays). The
/// field and the list keep the name as typed ("Chips").
String planItemInSentence(String item) {
  final name = item.trim();
  if (name.isEmpty) return name;
  final firstWord = name.split(' ').first;
  if (firstWord.length > 1 && firstWord == firstWord.toUpperCase()) {
    return name;
  }
  return name[0].toLowerCase() + name.substring(1);
}
