/// La bocina aplica lo que escribe la app (EQ, luces), pero lo que devuelve su
/// lectura solo cambia con sus propios botones. Al reconectar, la lectura puede
/// ser un valor viejo aunque la bocina esté usando lo último que mandó la app.
///
/// Regla: la app guarda lo que escribió ([savedWritten]) y lo que la bocina
/// informaba en ese momento ([savedReported]). Si la bocina sigue informando
/// eso mismo, nadie tocó sus botones desde entonces y vale lo de la app; si
/// informa otra cosa, se cambió en la bocina y vale [reported].
T resolveDeviceState<T>({
  required T reported,
  T? savedWritten,
  T? savedReported,
}) {
  if (savedWritten != null && savedReported == reported) return savedWritten;
  return reported;
}
