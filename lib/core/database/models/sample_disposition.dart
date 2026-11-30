/// One local row of Arsip Gudang NT, Keluar Gudang NT or Kirim Lab External.
/// The three tables share these columns; the DAO says which activity it is.
class SampleDisposition {
  final int? id;
  final int dataSampelPupukId;
  final String kodeSampel;
  final String tanggal;
  final String foto;
  final String? catatan;
  final String status;
  final String? errorMessage;
  final String createdAt;
  final String? updatedAt;

  SampleDisposition({
    this.id,
    required this.dataSampelPupukId,
    required this.kodeSampel,
    required this.tanggal,
    required this.foto,
    this.catatan,
    this.status = 'not_uploaded',
    this.errorMessage,
    required this.createdAt,
    this.updatedAt,
  });

  factory SampleDisposition.fromJson(Map<String, dynamic> json) {
    return SampleDisposition(
      id: (json['id'] as num?)?.toInt(),
      dataSampelPupukId: json['data_sampel_pupuk_id'] as int,
      kodeSampel: json['kode_sampel'] as String,
      tanggal: json['tanggal'] as String,
      foto: (json['foto'] as String?) ?? '',
      catatan: json['catatan'] as String?,
      status: json['status'] as String? ?? 'not_uploaded',
      errorMessage: json['error_message'] as String?,
      createdAt: json['created_at'] as String,
      updatedAt: json['updated_at'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'data_sampel_pupuk_id': dataSampelPupukId,
      'kode_sampel': kodeSampel,
      'tanggal': tanggal,
      'foto': foto,
      'catatan': catatan,
      'status': status,
      'error_message': errorMessage,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
