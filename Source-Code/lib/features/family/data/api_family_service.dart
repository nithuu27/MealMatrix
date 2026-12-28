import '../../../core/network/meal_matrix_api_client.dart';

/// Shared family REST API service supporting family creation, join codes
/// (`MM-XXXX-XXXX`), rotation/revocation, member profiles, food preferences,
/// dislikes, allergies, and strict server-side family isolation.
class ApiFamilyService {
  ApiFamilyService(this._client);

  final MealMatrixApiClient _client;

  Future<Map<String, dynamic>> createFamily({
    required String name,
    String? description,
    int expectedMembers = 4,
    String? region,
    String currencyCode = 'INR',
  }) =>
      _client.createFamily(
        name: name.trim(),
        description: description?.trim(),
        expectedMembers: expectedMembers,
        region: region?.trim(),
        currencyCode: currencyCode,
      );

  Future<List<Map<String, dynamic>>> getMyFamilies() async {
    final List<dynamic> raw = await _client.myFamilies();
    return raw.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  Future<String> rotateJoinCode(String familyId, {int validDays = 30}) async {
    final Map<String, dynamic> res =
        await _client.rotateJoinCode(familyId, validDays: validDays);
    return (res['joinCode'] as String?) ?? '';
  }

  Future<void> revokeJoinCodes(String familyId) async {
    await _client.revokeJoinCodes(familyId);
  }

  Future<Map<String, dynamic>> joinByCode({
    required String code,
    required String displayName,
    String relationship = 'Member',
  }) =>
      _client.joinFamilyByCode(
        code: code.trim().toUpperCase(),
        displayName: displayName.trim(),
        relationship: relationship.trim(),
      );

  Future<List<Map<String, dynamic>>> listMembers(String familyId) async {
    final List<dynamic> raw = await _client.listFamilyMembers(familyId);
    return raw.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  Future<Map<String, dynamic>> saveMemberProfile({
    required String familyId,
    String? id,
    required String displayName,
    String relationship = 'Member',
    String ageGroup = 'Adult',
    String dietType = 'Vegetarian',
    double portionFactor = 1.0,
    int dailyCalorieTarget = 2000,
    List<String> preferences = const <String>[],
    List<String> dislikes = const <String>[],
    List<String> allergies = const <String>[],
    String? notes,
  }) =>
      _client.saveFamilyMember(familyId, <String, Object?>{
        if (id != null && id.isNotEmpty) 'id': id,
        'displayName': displayName.trim(),
        'relationship': relationship,
        'ageGroup': ageGroup,
        'dietType': dietType,
        'portionFactor': portionFactor,
        'dailyCalorieTarget': dailyCalorieTarget,
        'preferencesCsv': preferences.join(','),
        'dislikesCsv': dislikes.join(','),
        'allergiesCsv': allergies.join(','),
        'notes': notes,
      });

  Future<void> deleteMember(String familyId, String memberId) async {
    await _client.deleteFamilyMember(familyId, memberId);
  }
}
