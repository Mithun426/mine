String sortedPairId(String uidA, String uidB) {
  final uids = [uidA, uidB]..sort();
  return '${uids[0]}_${uids[1]}';
}

String swipeDocId(String actorUid, String targetUid) =>
    '${actorUid}_$targetUid';

int ageFromDob(DateTime dob, {DateTime? at}) {
  final today = at ?? DateTime.now();
  var age = today.year - dob.year;
  if (today.month < dob.month ||
      (today.month == dob.month && today.day < dob.day)) {
    age--;
  }
  return age;
}
