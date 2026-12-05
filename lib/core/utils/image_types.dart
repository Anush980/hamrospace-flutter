/// Image types the backend accepts for uploads: jpeg, jpg, png, webp.
String? imageContentType(String path) {
  final dot = path.lastIndexOf('.');
  if (dot < 0) return null;
  switch (path.substring(dot + 1).toLowerCase()) {
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'png':
      return 'image/png';
    case 'webp':
      return 'image/webp';
    default:
      return null;
  }
}

String fileNameOf(String path) => path.split(RegExp(r'[\\/]')).last;
