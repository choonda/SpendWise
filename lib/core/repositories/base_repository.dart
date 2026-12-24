abstract class BaseRepository<T> {
  /// Retrieves all items of type [T].
  Future<List<T>> getAll();

  /// Retrieves an item by its [id].
  Future<T?> getById(String id);

  /// Creates a new [item].
  Future<void> create(T item);

  /// Updates an existing [item].
  Future<void> update(T item);

  /// Deletes an item by its [id].
  Future<void> delete(String id);

}
