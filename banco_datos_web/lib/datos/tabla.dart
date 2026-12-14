/// Tabla de resultados: se usa para mostrar en pantalla y para exportar.
enum Tipo { texto, entero, dinero, porcentaje, variacion }

class Columna {
  final String nombre;
  final Tipo tipo;
  const Columna(this.nombre, [this.tipo = Tipo.texto]);
  bool get numerica => tipo != Tipo.texto;
}

class Tabla {
  final String titulo;
  final List<Columna> columnas;
  final List<List<Object>> filas;
  const Tabla(this.titulo, this.columnas, this.filas);
}

/// Formato para pantalla y PDF. Si el valor ya es texto, se deja igual.
String formatear(Object v, Tipo t) {
  if (v is String) return v;
  final n = v as num;
  return switch (t) {
    Tipo.dinero => '\$${miles(n, 2)}',
    Tipo.porcentaje => '${n.toStringAsFixed(1)} %',
    Tipo.variacion => '${n > 0 ? '+' : ''}${n.toStringAsFixed(1)} %',
    Tipo.entero => miles(n),
    Tipo.texto => '$n',
  };
}

/// Formato para CSV: números sin separador de miles ni símbolo.
String formatearCsv(Object v, Tipo t) {
  if (v is String) return v;
  final n = v as num;
  return t == Tipo.entero ? n.round().toString() : n.toStringAsFixed(t == Tipo.dinero ? 2 : 1);
}

String miles(num v, [int decimales = 0]) {
  final partes = v.abs().toStringAsFixed(decimales).split('.');
  final entero = partes[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return '${v < 0 ? '-' : ''}$entero${decimales > 0 ? '.${partes[1]}' : ''}';
}

/// 12500 -> 12.5k (para ejes de gráficas)
String abreviado(num v) => v >= 1000 ? '${(v / 1000).toStringAsFixed(v >= 10000 ? 0 : 1)}k' : v.toStringAsFixed(0);

int comparar(Object a, Object b) => (a is num && b is num) ? a.compareTo(b) : a.toString().compareTo(b.toString());
