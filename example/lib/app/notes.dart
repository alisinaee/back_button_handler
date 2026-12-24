/// The notes of the demo app.
enum Note {
  trip('Trip to Lisbon', 'Flight on Friday at 9:40. Pack the blue jacket and a charger.'),
  groceries('Groceries', 'Bread, olives, coffee, lemons.'),
  books('Book list', 'Finish the one on the desk before buying three more.');

  const Note(this.title, this.text);

  final String title;
  final String text;

  String get path => '/$name';
  String get editPath => '/$name/edit';
}
