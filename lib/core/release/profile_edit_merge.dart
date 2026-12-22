/// Three-way field merge: keep remote-only changes, keep local-only changes,
/// and reject two different edits to the same field rather than overwriting.
class ProfileEditMerge {
  static String resolve(String original, String current, String proposed) {
    if (proposed == original) return current;
    if (current == original || current == proposed) return proposed;
    throw StateError('Profile changed on another device. Reopen and review.');
  }
}
