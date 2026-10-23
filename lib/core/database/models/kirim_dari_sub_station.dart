class KirimDariSubStation {
  final int? id;
  final int dataSampelPupukId;
  final String kodeSampel;
  final String tanggalKirimDariSubStation;
  final String? fotoKirimDariSubStation;
  final String? namaPengirimSubStation;
  final String status;
  final String? errorMessage;
  final String createdAt;
  final String? updatedAt;

  KirimDariSubStation({
    this.id,
    required this.dataSampelPupukId,
    required this.kodeSampel,
    required this.tanggalKirimDariSubStation,
    this.fotoKirimDariSubStation,
    this.namaPengirimSubStation,
    this.status = 'not_uploaded',
    this.errorMessage,
    required this.createdAt,
    this.updatedAt,
  });

  factory KirimDariSubStation.fromJson(Map<String, dynamic> json) {
    return KirimDariSubStation(
      id: (json['id'] as num?)?.toInt(),
      dataSampelPupukId: json['data_sampel_pupuk_id'] as int,
      kodeSampel: json['kode_sampel'] as String,
      tanggalKirimDariSubStation: json['tanggal_kirim_dari_sub_station'] as String,
      fotoKirimDariSubStation: json['foto_kirim_dari_sub_station'] as String?,
      namaPengirimSubStation: json['nama_pengirim_sub_station'] as String?,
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
      'tanggal_kirim_dari_sub_station': tanggalKirimDariSubStation,
      'foto_kirim_dari_sub_station': fotoKirimDariSubStation,
      'nama_pengirim_sub_station': namaPengirimSubStation,
      'status': status,
      'error_message': errorMessage,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
