// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bible_database.dart';

// ignore_for_file: type=lint
class BibleVerses extends Table with TableInfo<BibleVerses, BibleVerse> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  BibleVerses(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _bookNumberMeta = const VerificationMeta(
    'bookNumber',
  );
  late final GeneratedColumn<int> bookNumber = GeneratedColumn<int>(
    'book_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _bookNameMeta = const VerificationMeta(
    'bookName',
  );
  late final GeneratedColumn<String> bookName = GeneratedColumn<String>(
    'book_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _chapterMeta = const VerificationMeta(
    'chapter',
  );
  late final GeneratedColumn<int> chapter = GeneratedColumn<int>(
    'chapter',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _verseNumberMeta = const VerificationMeta(
    'verseNumber',
  );
  late final GeneratedColumn<int> verseNumber = GeneratedColumn<int>(
    'verse_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _verseTextMeta = const VerificationMeta(
    'verseText',
  );
  late final GeneratedColumn<String> verseText = GeneratedColumn<String>(
    'verse_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _translationCodeMeta = const VerificationMeta(
    'translationCode',
  );
  late final GeneratedColumn<String> translationCode = GeneratedColumn<String>(
    'translation_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookNumber,
    bookName,
    chapter,
    verseNumber,
    verseText,
    translationCode,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bible_verses';
  @override
  VerificationContext validateIntegrity(
    Insertable<BibleVerse> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('book_number')) {
      context.handle(
        _bookNumberMeta,
        bookNumber.isAcceptableOrUnknown(data['book_number']!, _bookNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_bookNumberMeta);
    }
    if (data.containsKey('book_name')) {
      context.handle(
        _bookNameMeta,
        bookName.isAcceptableOrUnknown(data['book_name']!, _bookNameMeta),
      );
    } else if (isInserting) {
      context.missing(_bookNameMeta);
    }
    if (data.containsKey('chapter')) {
      context.handle(
        _chapterMeta,
        chapter.isAcceptableOrUnknown(data['chapter']!, _chapterMeta),
      );
    } else if (isInserting) {
      context.missing(_chapterMeta);
    }
    if (data.containsKey('verse_number')) {
      context.handle(
        _verseNumberMeta,
        verseNumber.isAcceptableOrUnknown(
          data['verse_number']!,
          _verseNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_verseNumberMeta);
    }
    if (data.containsKey('verse_text')) {
      context.handle(
        _verseTextMeta,
        verseText.isAcceptableOrUnknown(data['verse_text']!, _verseTextMeta),
      );
    } else if (isInserting) {
      context.missing(_verseTextMeta);
    }
    if (data.containsKey('translation_code')) {
      context.handle(
        _translationCodeMeta,
        translationCode.isAcceptableOrUnknown(
          data['translation_code']!,
          _translationCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_translationCodeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BibleVerse map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BibleVerse(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      bookNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}book_number'],
      )!,
      bookName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_name'],
      )!,
      chapter: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}chapter'],
      )!,
      verseNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}verse_number'],
      )!,
      verseText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verse_text'],
      )!,
      translationCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}translation_code'],
      )!,
    );
  }

  @override
  BibleVerses createAlias(String alias) {
    return BibleVerses(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class BibleVerse extends DataClass implements Insertable<BibleVerse> {
  final int id;
  final int bookNumber;
  final String bookName;
  final int chapter;
  final int verseNumber;
  final String verseText;
  final String translationCode;
  const BibleVerse({
    required this.id,
    required this.bookNumber,
    required this.bookName,
    required this.chapter,
    required this.verseNumber,
    required this.verseText,
    required this.translationCode,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['book_number'] = Variable<int>(bookNumber);
    map['book_name'] = Variable<String>(bookName);
    map['chapter'] = Variable<int>(chapter);
    map['verse_number'] = Variable<int>(verseNumber);
    map['verse_text'] = Variable<String>(verseText);
    map['translation_code'] = Variable<String>(translationCode);
    return map;
  }

  BibleVersesCompanion toCompanion(bool nullToAbsent) {
    return BibleVersesCompanion(
      id: Value(id),
      bookNumber: Value(bookNumber),
      bookName: Value(bookName),
      chapter: Value(chapter),
      verseNumber: Value(verseNumber),
      verseText: Value(verseText),
      translationCode: Value(translationCode),
    );
  }

  factory BibleVerse.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BibleVerse(
      id: serializer.fromJson<int>(json['id']),
      bookNumber: serializer.fromJson<int>(json['book_number']),
      bookName: serializer.fromJson<String>(json['book_name']),
      chapter: serializer.fromJson<int>(json['chapter']),
      verseNumber: serializer.fromJson<int>(json['verse_number']),
      verseText: serializer.fromJson<String>(json['verse_text']),
      translationCode: serializer.fromJson<String>(json['translation_code']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'book_number': serializer.toJson<int>(bookNumber),
      'book_name': serializer.toJson<String>(bookName),
      'chapter': serializer.toJson<int>(chapter),
      'verse_number': serializer.toJson<int>(verseNumber),
      'verse_text': serializer.toJson<String>(verseText),
      'translation_code': serializer.toJson<String>(translationCode),
    };
  }

  BibleVerse copyWith({
    int? id,
    int? bookNumber,
    String? bookName,
    int? chapter,
    int? verseNumber,
    String? verseText,
    String? translationCode,
  }) => BibleVerse(
    id: id ?? this.id,
    bookNumber: bookNumber ?? this.bookNumber,
    bookName: bookName ?? this.bookName,
    chapter: chapter ?? this.chapter,
    verseNumber: verseNumber ?? this.verseNumber,
    verseText: verseText ?? this.verseText,
    translationCode: translationCode ?? this.translationCode,
  );
  BibleVerse copyWithCompanion(BibleVersesCompanion data) {
    return BibleVerse(
      id: data.id.present ? data.id.value : this.id,
      bookNumber: data.bookNumber.present
          ? data.bookNumber.value
          : this.bookNumber,
      bookName: data.bookName.present ? data.bookName.value : this.bookName,
      chapter: data.chapter.present ? data.chapter.value : this.chapter,
      verseNumber: data.verseNumber.present
          ? data.verseNumber.value
          : this.verseNumber,
      verseText: data.verseText.present ? data.verseText.value : this.verseText,
      translationCode: data.translationCode.present
          ? data.translationCode.value
          : this.translationCode,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BibleVerse(')
          ..write('id: $id, ')
          ..write('bookNumber: $bookNumber, ')
          ..write('bookName: $bookName, ')
          ..write('chapter: $chapter, ')
          ..write('verseNumber: $verseNumber, ')
          ..write('verseText: $verseText, ')
          ..write('translationCode: $translationCode')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bookNumber,
    bookName,
    chapter,
    verseNumber,
    verseText,
    translationCode,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BibleVerse &&
          other.id == this.id &&
          other.bookNumber == this.bookNumber &&
          other.bookName == this.bookName &&
          other.chapter == this.chapter &&
          other.verseNumber == this.verseNumber &&
          other.verseText == this.verseText &&
          other.translationCode == this.translationCode);
}

class BibleVersesCompanion extends UpdateCompanion<BibleVerse> {
  final Value<int> id;
  final Value<int> bookNumber;
  final Value<String> bookName;
  final Value<int> chapter;
  final Value<int> verseNumber;
  final Value<String> verseText;
  final Value<String> translationCode;
  const BibleVersesCompanion({
    this.id = const Value.absent(),
    this.bookNumber = const Value.absent(),
    this.bookName = const Value.absent(),
    this.chapter = const Value.absent(),
    this.verseNumber = const Value.absent(),
    this.verseText = const Value.absent(),
    this.translationCode = const Value.absent(),
  });
  BibleVersesCompanion.insert({
    this.id = const Value.absent(),
    required int bookNumber,
    required String bookName,
    required int chapter,
    required int verseNumber,
    required String verseText,
    required String translationCode,
  }) : bookNumber = Value(bookNumber),
       bookName = Value(bookName),
       chapter = Value(chapter),
       verseNumber = Value(verseNumber),
       verseText = Value(verseText),
       translationCode = Value(translationCode);
  static Insertable<BibleVerse> custom({
    Expression<int>? id,
    Expression<int>? bookNumber,
    Expression<String>? bookName,
    Expression<int>? chapter,
    Expression<int>? verseNumber,
    Expression<String>? verseText,
    Expression<String>? translationCode,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookNumber != null) 'book_number': bookNumber,
      if (bookName != null) 'book_name': bookName,
      if (chapter != null) 'chapter': chapter,
      if (verseNumber != null) 'verse_number': verseNumber,
      if (verseText != null) 'verse_text': verseText,
      if (translationCode != null) 'translation_code': translationCode,
    });
  }

  BibleVersesCompanion copyWith({
    Value<int>? id,
    Value<int>? bookNumber,
    Value<String>? bookName,
    Value<int>? chapter,
    Value<int>? verseNumber,
    Value<String>? verseText,
    Value<String>? translationCode,
  }) {
    return BibleVersesCompanion(
      id: id ?? this.id,
      bookNumber: bookNumber ?? this.bookNumber,
      bookName: bookName ?? this.bookName,
      chapter: chapter ?? this.chapter,
      verseNumber: verseNumber ?? this.verseNumber,
      verseText: verseText ?? this.verseText,
      translationCode: translationCode ?? this.translationCode,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bookNumber.present) {
      map['book_number'] = Variable<int>(bookNumber.value);
    }
    if (bookName.present) {
      map['book_name'] = Variable<String>(bookName.value);
    }
    if (chapter.present) {
      map['chapter'] = Variable<int>(chapter.value);
    }
    if (verseNumber.present) {
      map['verse_number'] = Variable<int>(verseNumber.value);
    }
    if (verseText.present) {
      map['verse_text'] = Variable<String>(verseText.value);
    }
    if (translationCode.present) {
      map['translation_code'] = Variable<String>(translationCode.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BibleVersesCompanion(')
          ..write('id: $id, ')
          ..write('bookNumber: $bookNumber, ')
          ..write('bookName: $bookName, ')
          ..write('chapter: $chapter, ')
          ..write('verseNumber: $verseNumber, ')
          ..write('verseText: $verseText, ')
          ..write('translationCode: $translationCode')
          ..write(')'))
        .toString();
  }
}

class LectionaryReadings extends Table
    with TableInfo<LectionaryReadings, LectionaryReading> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LectionaryReadings(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _readingKeyMeta = const VerificationMeta(
    'readingKey',
  );
  late final GeneratedColumn<String> readingKey = GeneratedColumn<String>(
    'reading_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _readingTypeMeta = const VerificationMeta(
    'readingType',
  );
  late final GeneratedColumn<String> readingType = GeneratedColumn<String>(
    'reading_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _bookNumberMeta = const VerificationMeta(
    'bookNumber',
  );
  late final GeneratedColumn<int> bookNumber = GeneratedColumn<int>(
    'book_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _bookNameMeta = const VerificationMeta(
    'bookName',
  );
  late final GeneratedColumn<String> bookName = GeneratedColumn<String>(
    'book_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _chapterMeta = const VerificationMeta(
    'chapter',
  );
  late final GeneratedColumn<int> chapter = GeneratedColumn<int>(
    'chapter',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _verseRangeMeta = const VerificationMeta(
    'verseRange',
  );
  late final GeneratedColumn<String> verseRange = GeneratedColumn<String>(
    'verse_range',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _citationMeta = const VerificationMeta(
    'citation',
  );
  late final GeneratedColumn<String> citation = GeneratedColumn<String>(
    'citation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    readingKey,
    readingType,
    bookNumber,
    bookName,
    chapter,
    verseRange,
    citation,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lectionary_readings';
  @override
  VerificationContext validateIntegrity(
    Insertable<LectionaryReading> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('reading_key')) {
      context.handle(
        _readingKeyMeta,
        readingKey.isAcceptableOrUnknown(data['reading_key']!, _readingKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_readingKeyMeta);
    }
    if (data.containsKey('reading_type')) {
      context.handle(
        _readingTypeMeta,
        readingType.isAcceptableOrUnknown(
          data['reading_type']!,
          _readingTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_readingTypeMeta);
    }
    if (data.containsKey('book_number')) {
      context.handle(
        _bookNumberMeta,
        bookNumber.isAcceptableOrUnknown(data['book_number']!, _bookNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_bookNumberMeta);
    }
    if (data.containsKey('book_name')) {
      context.handle(
        _bookNameMeta,
        bookName.isAcceptableOrUnknown(data['book_name']!, _bookNameMeta),
      );
    } else if (isInserting) {
      context.missing(_bookNameMeta);
    }
    if (data.containsKey('chapter')) {
      context.handle(
        _chapterMeta,
        chapter.isAcceptableOrUnknown(data['chapter']!, _chapterMeta),
      );
    } else if (isInserting) {
      context.missing(_chapterMeta);
    }
    if (data.containsKey('verse_range')) {
      context.handle(
        _verseRangeMeta,
        verseRange.isAcceptableOrUnknown(data['verse_range']!, _verseRangeMeta),
      );
    } else if (isInserting) {
      context.missing(_verseRangeMeta);
    }
    if (data.containsKey('citation')) {
      context.handle(
        _citationMeta,
        citation.isAcceptableOrUnknown(data['citation']!, _citationMeta),
      );
    } else if (isInserting) {
      context.missing(_citationMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LectionaryReading map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LectionaryReading(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      readingKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reading_key'],
      )!,
      readingType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reading_type'],
      )!,
      bookNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}book_number'],
      )!,
      bookName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_name'],
      )!,
      chapter: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}chapter'],
      )!,
      verseRange: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verse_range'],
      )!,
      citation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}citation'],
      )!,
    );
  }

  @override
  LectionaryReadings createAlias(String alias) {
    return LectionaryReadings(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LectionaryReading extends DataClass
    implements Insertable<LectionaryReading> {
  final int id;
  final String readingKey;
  final String readingType;
  final int bookNumber;
  final String bookName;
  final int chapter;
  final String verseRange;
  final String citation;
  const LectionaryReading({
    required this.id,
    required this.readingKey,
    required this.readingType,
    required this.bookNumber,
    required this.bookName,
    required this.chapter,
    required this.verseRange,
    required this.citation,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['reading_key'] = Variable<String>(readingKey);
    map['reading_type'] = Variable<String>(readingType);
    map['book_number'] = Variable<int>(bookNumber);
    map['book_name'] = Variable<String>(bookName);
    map['chapter'] = Variable<int>(chapter);
    map['verse_range'] = Variable<String>(verseRange);
    map['citation'] = Variable<String>(citation);
    return map;
  }

  LectionaryReadingsCompanion toCompanion(bool nullToAbsent) {
    return LectionaryReadingsCompanion(
      id: Value(id),
      readingKey: Value(readingKey),
      readingType: Value(readingType),
      bookNumber: Value(bookNumber),
      bookName: Value(bookName),
      chapter: Value(chapter),
      verseRange: Value(verseRange),
      citation: Value(citation),
    );
  }

  factory LectionaryReading.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LectionaryReading(
      id: serializer.fromJson<int>(json['id']),
      readingKey: serializer.fromJson<String>(json['reading_key']),
      readingType: serializer.fromJson<String>(json['reading_type']),
      bookNumber: serializer.fromJson<int>(json['book_number']),
      bookName: serializer.fromJson<String>(json['book_name']),
      chapter: serializer.fromJson<int>(json['chapter']),
      verseRange: serializer.fromJson<String>(json['verse_range']),
      citation: serializer.fromJson<String>(json['citation']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'reading_key': serializer.toJson<String>(readingKey),
      'reading_type': serializer.toJson<String>(readingType),
      'book_number': serializer.toJson<int>(bookNumber),
      'book_name': serializer.toJson<String>(bookName),
      'chapter': serializer.toJson<int>(chapter),
      'verse_range': serializer.toJson<String>(verseRange),
      'citation': serializer.toJson<String>(citation),
    };
  }

  LectionaryReading copyWith({
    int? id,
    String? readingKey,
    String? readingType,
    int? bookNumber,
    String? bookName,
    int? chapter,
    String? verseRange,
    String? citation,
  }) => LectionaryReading(
    id: id ?? this.id,
    readingKey: readingKey ?? this.readingKey,
    readingType: readingType ?? this.readingType,
    bookNumber: bookNumber ?? this.bookNumber,
    bookName: bookName ?? this.bookName,
    chapter: chapter ?? this.chapter,
    verseRange: verseRange ?? this.verseRange,
    citation: citation ?? this.citation,
  );
  LectionaryReading copyWithCompanion(LectionaryReadingsCompanion data) {
    return LectionaryReading(
      id: data.id.present ? data.id.value : this.id,
      readingKey: data.readingKey.present
          ? data.readingKey.value
          : this.readingKey,
      readingType: data.readingType.present
          ? data.readingType.value
          : this.readingType,
      bookNumber: data.bookNumber.present
          ? data.bookNumber.value
          : this.bookNumber,
      bookName: data.bookName.present ? data.bookName.value : this.bookName,
      chapter: data.chapter.present ? data.chapter.value : this.chapter,
      verseRange: data.verseRange.present
          ? data.verseRange.value
          : this.verseRange,
      citation: data.citation.present ? data.citation.value : this.citation,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LectionaryReading(')
          ..write('id: $id, ')
          ..write('readingKey: $readingKey, ')
          ..write('readingType: $readingType, ')
          ..write('bookNumber: $bookNumber, ')
          ..write('bookName: $bookName, ')
          ..write('chapter: $chapter, ')
          ..write('verseRange: $verseRange, ')
          ..write('citation: $citation')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    readingKey,
    readingType,
    bookNumber,
    bookName,
    chapter,
    verseRange,
    citation,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LectionaryReading &&
          other.id == this.id &&
          other.readingKey == this.readingKey &&
          other.readingType == this.readingType &&
          other.bookNumber == this.bookNumber &&
          other.bookName == this.bookName &&
          other.chapter == this.chapter &&
          other.verseRange == this.verseRange &&
          other.citation == this.citation);
}

class LectionaryReadingsCompanion extends UpdateCompanion<LectionaryReading> {
  final Value<int> id;
  final Value<String> readingKey;
  final Value<String> readingType;
  final Value<int> bookNumber;
  final Value<String> bookName;
  final Value<int> chapter;
  final Value<String> verseRange;
  final Value<String> citation;
  const LectionaryReadingsCompanion({
    this.id = const Value.absent(),
    this.readingKey = const Value.absent(),
    this.readingType = const Value.absent(),
    this.bookNumber = const Value.absent(),
    this.bookName = const Value.absent(),
    this.chapter = const Value.absent(),
    this.verseRange = const Value.absent(),
    this.citation = const Value.absent(),
  });
  LectionaryReadingsCompanion.insert({
    this.id = const Value.absent(),
    required String readingKey,
    required String readingType,
    required int bookNumber,
    required String bookName,
    required int chapter,
    required String verseRange,
    required String citation,
  }) : readingKey = Value(readingKey),
       readingType = Value(readingType),
       bookNumber = Value(bookNumber),
       bookName = Value(bookName),
       chapter = Value(chapter),
       verseRange = Value(verseRange),
       citation = Value(citation);
  static Insertable<LectionaryReading> custom({
    Expression<int>? id,
    Expression<String>? readingKey,
    Expression<String>? readingType,
    Expression<int>? bookNumber,
    Expression<String>? bookName,
    Expression<int>? chapter,
    Expression<String>? verseRange,
    Expression<String>? citation,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (readingKey != null) 'reading_key': readingKey,
      if (readingType != null) 'reading_type': readingType,
      if (bookNumber != null) 'book_number': bookNumber,
      if (bookName != null) 'book_name': bookName,
      if (chapter != null) 'chapter': chapter,
      if (verseRange != null) 'verse_range': verseRange,
      if (citation != null) 'citation': citation,
    });
  }

  LectionaryReadingsCompanion copyWith({
    Value<int>? id,
    Value<String>? readingKey,
    Value<String>? readingType,
    Value<int>? bookNumber,
    Value<String>? bookName,
    Value<int>? chapter,
    Value<String>? verseRange,
    Value<String>? citation,
  }) {
    return LectionaryReadingsCompanion(
      id: id ?? this.id,
      readingKey: readingKey ?? this.readingKey,
      readingType: readingType ?? this.readingType,
      bookNumber: bookNumber ?? this.bookNumber,
      bookName: bookName ?? this.bookName,
      chapter: chapter ?? this.chapter,
      verseRange: verseRange ?? this.verseRange,
      citation: citation ?? this.citation,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (readingKey.present) {
      map['reading_key'] = Variable<String>(readingKey.value);
    }
    if (readingType.present) {
      map['reading_type'] = Variable<String>(readingType.value);
    }
    if (bookNumber.present) {
      map['book_number'] = Variable<int>(bookNumber.value);
    }
    if (bookName.present) {
      map['book_name'] = Variable<String>(bookName.value);
    }
    if (chapter.present) {
      map['chapter'] = Variable<int>(chapter.value);
    }
    if (verseRange.present) {
      map['verse_range'] = Variable<String>(verseRange.value);
    }
    if (citation.present) {
      map['citation'] = Variable<String>(citation.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LectionaryReadingsCompanion(')
          ..write('id: $id, ')
          ..write('readingKey: $readingKey, ')
          ..write('readingType: $readingType, ')
          ..write('bookNumber: $bookNumber, ')
          ..write('bookName: $bookName, ')
          ..write('chapter: $chapter, ')
          ..write('verseRange: $verseRange, ')
          ..write('citation: $citation')
          ..write(')'))
        .toString();
  }
}

class FavoritePassages extends Table
    with TableInfo<FavoritePassages, FavoritePassage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  FavoritePassages(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _bookNumberMeta = const VerificationMeta(
    'bookNumber',
  );
  late final GeneratedColumn<int> bookNumber = GeneratedColumn<int>(
    'book_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _bookNameMeta = const VerificationMeta(
    'bookName',
  );
  late final GeneratedColumn<String> bookName = GeneratedColumn<String>(
    'book_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _chapterMeta = const VerificationMeta(
    'chapter',
  );
  late final GeneratedColumn<int> chapter = GeneratedColumn<int>(
    'chapter',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _startVerseMeta = const VerificationMeta(
    'startVerse',
  );
  late final GeneratedColumn<int> startVerse = GeneratedColumn<int>(
    'start_verse',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _endVerseMeta = const VerificationMeta(
    'endVerse',
  );
  late final GeneratedColumn<int> endVerse = GeneratedColumn<int>(
    'end_verse',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _textPreviewMeta = const VerificationMeta(
    'textPreview',
  );
  late final GeneratedColumn<String> textPreview = GeneratedColumn<String>(
    'text_preview',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookNumber,
    bookName,
    chapter,
    startVerse,
    endVerse,
    textPreview,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'favorite_passages';
  @override
  VerificationContext validateIntegrity(
    Insertable<FavoritePassage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('book_number')) {
      context.handle(
        _bookNumberMeta,
        bookNumber.isAcceptableOrUnknown(data['book_number']!, _bookNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_bookNumberMeta);
    }
    if (data.containsKey('book_name')) {
      context.handle(
        _bookNameMeta,
        bookName.isAcceptableOrUnknown(data['book_name']!, _bookNameMeta),
      );
    } else if (isInserting) {
      context.missing(_bookNameMeta);
    }
    if (data.containsKey('chapter')) {
      context.handle(
        _chapterMeta,
        chapter.isAcceptableOrUnknown(data['chapter']!, _chapterMeta),
      );
    } else if (isInserting) {
      context.missing(_chapterMeta);
    }
    if (data.containsKey('start_verse')) {
      context.handle(
        _startVerseMeta,
        startVerse.isAcceptableOrUnknown(data['start_verse']!, _startVerseMeta),
      );
    } else if (isInserting) {
      context.missing(_startVerseMeta);
    }
    if (data.containsKey('end_verse')) {
      context.handle(
        _endVerseMeta,
        endVerse.isAcceptableOrUnknown(data['end_verse']!, _endVerseMeta),
      );
    } else if (isInserting) {
      context.missing(_endVerseMeta);
    }
    if (data.containsKey('text_preview')) {
      context.handle(
        _textPreviewMeta,
        textPreview.isAcceptableOrUnknown(
          data['text_preview']!,
          _textPreviewMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_textPreviewMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FavoritePassage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FavoritePassage(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      bookNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}book_number'],
      )!,
      bookName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_name'],
      )!,
      chapter: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}chapter'],
      )!,
      startVerse: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_verse'],
      )!,
      endVerse: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_verse'],
      )!,
      textPreview: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text_preview'],
      )!,
    );
  }

  @override
  FavoritePassages createAlias(String alias) {
    return FavoritePassages(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class FavoritePassage extends DataClass implements Insertable<FavoritePassage> {
  final int id;
  final int bookNumber;
  final String bookName;
  final int chapter;
  final int startVerse;
  final int endVerse;
  final String textPreview;
  const FavoritePassage({
    required this.id,
    required this.bookNumber,
    required this.bookName,
    required this.chapter,
    required this.startVerse,
    required this.endVerse,
    required this.textPreview,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['book_number'] = Variable<int>(bookNumber);
    map['book_name'] = Variable<String>(bookName);
    map['chapter'] = Variable<int>(chapter);
    map['start_verse'] = Variable<int>(startVerse);
    map['end_verse'] = Variable<int>(endVerse);
    map['text_preview'] = Variable<String>(textPreview);
    return map;
  }

  FavoritePassagesCompanion toCompanion(bool nullToAbsent) {
    return FavoritePassagesCompanion(
      id: Value(id),
      bookNumber: Value(bookNumber),
      bookName: Value(bookName),
      chapter: Value(chapter),
      startVerse: Value(startVerse),
      endVerse: Value(endVerse),
      textPreview: Value(textPreview),
    );
  }

  factory FavoritePassage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FavoritePassage(
      id: serializer.fromJson<int>(json['id']),
      bookNumber: serializer.fromJson<int>(json['book_number']),
      bookName: serializer.fromJson<String>(json['book_name']),
      chapter: serializer.fromJson<int>(json['chapter']),
      startVerse: serializer.fromJson<int>(json['start_verse']),
      endVerse: serializer.fromJson<int>(json['end_verse']),
      textPreview: serializer.fromJson<String>(json['text_preview']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'book_number': serializer.toJson<int>(bookNumber),
      'book_name': serializer.toJson<String>(bookName),
      'chapter': serializer.toJson<int>(chapter),
      'start_verse': serializer.toJson<int>(startVerse),
      'end_verse': serializer.toJson<int>(endVerse),
      'text_preview': serializer.toJson<String>(textPreview),
    };
  }

  FavoritePassage copyWith({
    int? id,
    int? bookNumber,
    String? bookName,
    int? chapter,
    int? startVerse,
    int? endVerse,
    String? textPreview,
  }) => FavoritePassage(
    id: id ?? this.id,
    bookNumber: bookNumber ?? this.bookNumber,
    bookName: bookName ?? this.bookName,
    chapter: chapter ?? this.chapter,
    startVerse: startVerse ?? this.startVerse,
    endVerse: endVerse ?? this.endVerse,
    textPreview: textPreview ?? this.textPreview,
  );
  FavoritePassage copyWithCompanion(FavoritePassagesCompanion data) {
    return FavoritePassage(
      id: data.id.present ? data.id.value : this.id,
      bookNumber: data.bookNumber.present
          ? data.bookNumber.value
          : this.bookNumber,
      bookName: data.bookName.present ? data.bookName.value : this.bookName,
      chapter: data.chapter.present ? data.chapter.value : this.chapter,
      startVerse: data.startVerse.present
          ? data.startVerse.value
          : this.startVerse,
      endVerse: data.endVerse.present ? data.endVerse.value : this.endVerse,
      textPreview: data.textPreview.present
          ? data.textPreview.value
          : this.textPreview,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FavoritePassage(')
          ..write('id: $id, ')
          ..write('bookNumber: $bookNumber, ')
          ..write('bookName: $bookName, ')
          ..write('chapter: $chapter, ')
          ..write('startVerse: $startVerse, ')
          ..write('endVerse: $endVerse, ')
          ..write('textPreview: $textPreview')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bookNumber,
    bookName,
    chapter,
    startVerse,
    endVerse,
    textPreview,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FavoritePassage &&
          other.id == this.id &&
          other.bookNumber == this.bookNumber &&
          other.bookName == this.bookName &&
          other.chapter == this.chapter &&
          other.startVerse == this.startVerse &&
          other.endVerse == this.endVerse &&
          other.textPreview == this.textPreview);
}

class FavoritePassagesCompanion extends UpdateCompanion<FavoritePassage> {
  final Value<int> id;
  final Value<int> bookNumber;
  final Value<String> bookName;
  final Value<int> chapter;
  final Value<int> startVerse;
  final Value<int> endVerse;
  final Value<String> textPreview;
  const FavoritePassagesCompanion({
    this.id = const Value.absent(),
    this.bookNumber = const Value.absent(),
    this.bookName = const Value.absent(),
    this.chapter = const Value.absent(),
    this.startVerse = const Value.absent(),
    this.endVerse = const Value.absent(),
    this.textPreview = const Value.absent(),
  });
  FavoritePassagesCompanion.insert({
    this.id = const Value.absent(),
    required int bookNumber,
    required String bookName,
    required int chapter,
    required int startVerse,
    required int endVerse,
    required String textPreview,
  }) : bookNumber = Value(bookNumber),
       bookName = Value(bookName),
       chapter = Value(chapter),
       startVerse = Value(startVerse),
       endVerse = Value(endVerse),
       textPreview = Value(textPreview);
  static Insertable<FavoritePassage> custom({
    Expression<int>? id,
    Expression<int>? bookNumber,
    Expression<String>? bookName,
    Expression<int>? chapter,
    Expression<int>? startVerse,
    Expression<int>? endVerse,
    Expression<String>? textPreview,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookNumber != null) 'book_number': bookNumber,
      if (bookName != null) 'book_name': bookName,
      if (chapter != null) 'chapter': chapter,
      if (startVerse != null) 'start_verse': startVerse,
      if (endVerse != null) 'end_verse': endVerse,
      if (textPreview != null) 'text_preview': textPreview,
    });
  }

  FavoritePassagesCompanion copyWith({
    Value<int>? id,
    Value<int>? bookNumber,
    Value<String>? bookName,
    Value<int>? chapter,
    Value<int>? startVerse,
    Value<int>? endVerse,
    Value<String>? textPreview,
  }) {
    return FavoritePassagesCompanion(
      id: id ?? this.id,
      bookNumber: bookNumber ?? this.bookNumber,
      bookName: bookName ?? this.bookName,
      chapter: chapter ?? this.chapter,
      startVerse: startVerse ?? this.startVerse,
      endVerse: endVerse ?? this.endVerse,
      textPreview: textPreview ?? this.textPreview,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bookNumber.present) {
      map['book_number'] = Variable<int>(bookNumber.value);
    }
    if (bookName.present) {
      map['book_name'] = Variable<String>(bookName.value);
    }
    if (chapter.present) {
      map['chapter'] = Variable<int>(chapter.value);
    }
    if (startVerse.present) {
      map['start_verse'] = Variable<int>(startVerse.value);
    }
    if (endVerse.present) {
      map['end_verse'] = Variable<int>(endVerse.value);
    }
    if (textPreview.present) {
      map['text_preview'] = Variable<String>(textPreview.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FavoritePassagesCompanion(')
          ..write('id: $id, ')
          ..write('bookNumber: $bookNumber, ')
          ..write('bookName: $bookName, ')
          ..write('chapter: $chapter, ')
          ..write('startVerse: $startVerse, ')
          ..write('endVerse: $endVerse, ')
          ..write('textPreview: $textPreview')
          ..write(')'))
        .toString();
  }
}

class UserComments extends Table with TableInfo<UserComments, UserComment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  UserComments(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  late final GeneratedColumn<String> documentId = GeneratedColumn<String>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sectionIndexMeta = const VerificationMeta(
    'sectionIndex',
  );
  late final GeneratedColumn<int> sectionIndex = GeneratedColumn<int>(
    'section_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _nodeIdMeta = const VerificationMeta('nodeId');
  late final GeneratedColumn<String> nodeId = GeneratedColumn<String>(
    'node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _commentTextMeta = const VerificationMeta(
    'commentText',
  );
  late final GeneratedColumn<String> commentText = GeneratedColumn<String>(
    'comment_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _textPreviewMeta = const VerificationMeta(
    'textPreview',
  );
  late final GeneratedColumn<String> textPreview = GeneratedColumn<String>(
    'text_preview',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    documentId,
    sectionIndex,
    nodeId,
    commentText,
    textPreview,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_comments';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserComment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_documentIdMeta);
    }
    if (data.containsKey('section_index')) {
      context.handle(
        _sectionIndexMeta,
        sectionIndex.isAcceptableOrUnknown(
          data['section_index']!,
          _sectionIndexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sectionIndexMeta);
    }
    if (data.containsKey('node_id')) {
      context.handle(
        _nodeIdMeta,
        nodeId.isAcceptableOrUnknown(data['node_id']!, _nodeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nodeIdMeta);
    }
    if (data.containsKey('comment_text')) {
      context.handle(
        _commentTextMeta,
        commentText.isAcceptableOrUnknown(
          data['comment_text']!,
          _commentTextMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_commentTextMeta);
    }
    if (data.containsKey('text_preview')) {
      context.handle(
        _textPreviewMeta,
        textPreview.isAcceptableOrUnknown(
          data['text_preview']!,
          _textPreviewMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserComment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserComment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}document_id'],
      )!,
      sectionIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}section_index'],
      )!,
      nodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}node_id'],
      )!,
      commentText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comment_text'],
      )!,
      textPreview: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text_preview'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  UserComments createAlias(String alias) {
    return UserComments(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class UserComment extends DataClass implements Insertable<UserComment> {
  final int id;
  final String documentId;
  final int sectionIndex;
  final String nodeId;
  final String commentText;
  final String? textPreview;
  final DateTime createdAt;
  const UserComment({
    required this.id,
    required this.documentId,
    required this.sectionIndex,
    required this.nodeId,
    required this.commentText,
    this.textPreview,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['document_id'] = Variable<String>(documentId);
    map['section_index'] = Variable<int>(sectionIndex);
    map['node_id'] = Variable<String>(nodeId);
    map['comment_text'] = Variable<String>(commentText);
    if (!nullToAbsent || textPreview != null) {
      map['text_preview'] = Variable<String>(textPreview);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  UserCommentsCompanion toCompanion(bool nullToAbsent) {
    return UserCommentsCompanion(
      id: Value(id),
      documentId: Value(documentId),
      sectionIndex: Value(sectionIndex),
      nodeId: Value(nodeId),
      commentText: Value(commentText),
      textPreview: textPreview == null && nullToAbsent
          ? const Value.absent()
          : Value(textPreview),
      createdAt: Value(createdAt),
    );
  }

  factory UserComment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserComment(
      id: serializer.fromJson<int>(json['id']),
      documentId: serializer.fromJson<String>(json['document_id']),
      sectionIndex: serializer.fromJson<int>(json['section_index']),
      nodeId: serializer.fromJson<String>(json['node_id']),
      commentText: serializer.fromJson<String>(json['comment_text']),
      textPreview: serializer.fromJson<String?>(json['text_preview']),
      createdAt: serializer.fromJson<DateTime>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'document_id': serializer.toJson<String>(documentId),
      'section_index': serializer.toJson<int>(sectionIndex),
      'node_id': serializer.toJson<String>(nodeId),
      'comment_text': serializer.toJson<String>(commentText),
      'text_preview': serializer.toJson<String?>(textPreview),
      'created_at': serializer.toJson<DateTime>(createdAt),
    };
  }

  UserComment copyWith({
    int? id,
    String? documentId,
    int? sectionIndex,
    String? nodeId,
    String? commentText,
    Value<String?> textPreview = const Value.absent(),
    DateTime? createdAt,
  }) => UserComment(
    id: id ?? this.id,
    documentId: documentId ?? this.documentId,
    sectionIndex: sectionIndex ?? this.sectionIndex,
    nodeId: nodeId ?? this.nodeId,
    commentText: commentText ?? this.commentText,
    textPreview: textPreview.present ? textPreview.value : this.textPreview,
    createdAt: createdAt ?? this.createdAt,
  );
  UserComment copyWithCompanion(UserCommentsCompanion data) {
    return UserComment(
      id: data.id.present ? data.id.value : this.id,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      sectionIndex: data.sectionIndex.present
          ? data.sectionIndex.value
          : this.sectionIndex,
      nodeId: data.nodeId.present ? data.nodeId.value : this.nodeId,
      commentText: data.commentText.present
          ? data.commentText.value
          : this.commentText,
      textPreview: data.textPreview.present
          ? data.textPreview.value
          : this.textPreview,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserComment(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('sectionIndex: $sectionIndex, ')
          ..write('nodeId: $nodeId, ')
          ..write('commentText: $commentText, ')
          ..write('textPreview: $textPreview, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    documentId,
    sectionIndex,
    nodeId,
    commentText,
    textPreview,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserComment &&
          other.id == this.id &&
          other.documentId == this.documentId &&
          other.sectionIndex == this.sectionIndex &&
          other.nodeId == this.nodeId &&
          other.commentText == this.commentText &&
          other.textPreview == this.textPreview &&
          other.createdAt == this.createdAt);
}

class UserCommentsCompanion extends UpdateCompanion<UserComment> {
  final Value<int> id;
  final Value<String> documentId;
  final Value<int> sectionIndex;
  final Value<String> nodeId;
  final Value<String> commentText;
  final Value<String?> textPreview;
  final Value<DateTime> createdAt;
  const UserCommentsCompanion({
    this.id = const Value.absent(),
    this.documentId = const Value.absent(),
    this.sectionIndex = const Value.absent(),
    this.nodeId = const Value.absent(),
    this.commentText = const Value.absent(),
    this.textPreview = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  UserCommentsCompanion.insert({
    this.id = const Value.absent(),
    required String documentId,
    required int sectionIndex,
    required String nodeId,
    required String commentText,
    this.textPreview = const Value.absent(),
    required DateTime createdAt,
  }) : documentId = Value(documentId),
       sectionIndex = Value(sectionIndex),
       nodeId = Value(nodeId),
       commentText = Value(commentText),
       createdAt = Value(createdAt);
  static Insertable<UserComment> custom({
    Expression<int>? id,
    Expression<String>? documentId,
    Expression<int>? sectionIndex,
    Expression<String>? nodeId,
    Expression<String>? commentText,
    Expression<String>? textPreview,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (documentId != null) 'document_id': documentId,
      if (sectionIndex != null) 'section_index': sectionIndex,
      if (nodeId != null) 'node_id': nodeId,
      if (commentText != null) 'comment_text': commentText,
      if (textPreview != null) 'text_preview': textPreview,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  UserCommentsCompanion copyWith({
    Value<int>? id,
    Value<String>? documentId,
    Value<int>? sectionIndex,
    Value<String>? nodeId,
    Value<String>? commentText,
    Value<String?>? textPreview,
    Value<DateTime>? createdAt,
  }) {
    return UserCommentsCompanion(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      sectionIndex: sectionIndex ?? this.sectionIndex,
      nodeId: nodeId ?? this.nodeId,
      commentText: commentText ?? this.commentText,
      textPreview: textPreview ?? this.textPreview,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (documentId.present) {
      map['document_id'] = Variable<String>(documentId.value);
    }
    if (sectionIndex.present) {
      map['section_index'] = Variable<int>(sectionIndex.value);
    }
    if (nodeId.present) {
      map['node_id'] = Variable<String>(nodeId.value);
    }
    if (commentText.present) {
      map['comment_text'] = Variable<String>(commentText.value);
    }
    if (textPreview.present) {
      map['text_preview'] = Variable<String>(textPreview.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserCommentsCompanion(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('sectionIndex: $sectionIndex, ')
          ..write('nodeId: $nodeId, ')
          ..write('commentText: $commentText, ')
          ..write('textPreview: $textPreview, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class LibraryBookmarks extends Table
    with TableInfo<LibraryBookmarks, LibraryBookmark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LibraryBookmarks(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  late final GeneratedColumn<String> documentId = GeneratedColumn<String>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sectionIndexMeta = const VerificationMeta(
    'sectionIndex',
  );
  late final GeneratedColumn<int> sectionIndex = GeneratedColumn<int>(
    'section_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _nodeIdMeta = const VerificationMeta('nodeId');
  late final GeneratedColumn<String> nodeId = GeneratedColumn<String>(
    'node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _textPreviewMeta = const VerificationMeta(
    'textPreview',
  );
  late final GeneratedColumn<String> textPreview = GeneratedColumn<String>(
    'text_preview',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    documentId,
    sectionIndex,
    nodeId,
    textPreview,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'library_bookmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<LibraryBookmark> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_documentIdMeta);
    }
    if (data.containsKey('section_index')) {
      context.handle(
        _sectionIndexMeta,
        sectionIndex.isAcceptableOrUnknown(
          data['section_index']!,
          _sectionIndexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sectionIndexMeta);
    }
    if (data.containsKey('node_id')) {
      context.handle(
        _nodeIdMeta,
        nodeId.isAcceptableOrUnknown(data['node_id']!, _nodeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nodeIdMeta);
    }
    if (data.containsKey('text_preview')) {
      context.handle(
        _textPreviewMeta,
        textPreview.isAcceptableOrUnknown(
          data['text_preview']!,
          _textPreviewMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_textPreviewMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LibraryBookmark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LibraryBookmark(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}document_id'],
      )!,
      sectionIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}section_index'],
      )!,
      nodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}node_id'],
      )!,
      textPreview: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text_preview'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  LibraryBookmarks createAlias(String alias) {
    return LibraryBookmarks(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LibraryBookmark extends DataClass implements Insertable<LibraryBookmark> {
  final int id;
  final String documentId;
  final int sectionIndex;
  final String nodeId;
  final String textPreview;
  final DateTime createdAt;
  const LibraryBookmark({
    required this.id,
    required this.documentId,
    required this.sectionIndex,
    required this.nodeId,
    required this.textPreview,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['document_id'] = Variable<String>(documentId);
    map['section_index'] = Variable<int>(sectionIndex);
    map['node_id'] = Variable<String>(nodeId);
    map['text_preview'] = Variable<String>(textPreview);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  LibraryBookmarksCompanion toCompanion(bool nullToAbsent) {
    return LibraryBookmarksCompanion(
      id: Value(id),
      documentId: Value(documentId),
      sectionIndex: Value(sectionIndex),
      nodeId: Value(nodeId),
      textPreview: Value(textPreview),
      createdAt: Value(createdAt),
    );
  }

  factory LibraryBookmark.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LibraryBookmark(
      id: serializer.fromJson<int>(json['id']),
      documentId: serializer.fromJson<String>(json['document_id']),
      sectionIndex: serializer.fromJson<int>(json['section_index']),
      nodeId: serializer.fromJson<String>(json['node_id']),
      textPreview: serializer.fromJson<String>(json['text_preview']),
      createdAt: serializer.fromJson<DateTime>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'document_id': serializer.toJson<String>(documentId),
      'section_index': serializer.toJson<int>(sectionIndex),
      'node_id': serializer.toJson<String>(nodeId),
      'text_preview': serializer.toJson<String>(textPreview),
      'created_at': serializer.toJson<DateTime>(createdAt),
    };
  }

  LibraryBookmark copyWith({
    int? id,
    String? documentId,
    int? sectionIndex,
    String? nodeId,
    String? textPreview,
    DateTime? createdAt,
  }) => LibraryBookmark(
    id: id ?? this.id,
    documentId: documentId ?? this.documentId,
    sectionIndex: sectionIndex ?? this.sectionIndex,
    nodeId: nodeId ?? this.nodeId,
    textPreview: textPreview ?? this.textPreview,
    createdAt: createdAt ?? this.createdAt,
  );
  LibraryBookmark copyWithCompanion(LibraryBookmarksCompanion data) {
    return LibraryBookmark(
      id: data.id.present ? data.id.value : this.id,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      sectionIndex: data.sectionIndex.present
          ? data.sectionIndex.value
          : this.sectionIndex,
      nodeId: data.nodeId.present ? data.nodeId.value : this.nodeId,
      textPreview: data.textPreview.present
          ? data.textPreview.value
          : this.textPreview,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LibraryBookmark(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('sectionIndex: $sectionIndex, ')
          ..write('nodeId: $nodeId, ')
          ..write('textPreview: $textPreview, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, documentId, sectionIndex, nodeId, textPreview, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LibraryBookmark &&
          other.id == this.id &&
          other.documentId == this.documentId &&
          other.sectionIndex == this.sectionIndex &&
          other.nodeId == this.nodeId &&
          other.textPreview == this.textPreview &&
          other.createdAt == this.createdAt);
}

class LibraryBookmarksCompanion extends UpdateCompanion<LibraryBookmark> {
  final Value<int> id;
  final Value<String> documentId;
  final Value<int> sectionIndex;
  final Value<String> nodeId;
  final Value<String> textPreview;
  final Value<DateTime> createdAt;
  const LibraryBookmarksCompanion({
    this.id = const Value.absent(),
    this.documentId = const Value.absent(),
    this.sectionIndex = const Value.absent(),
    this.nodeId = const Value.absent(),
    this.textPreview = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  LibraryBookmarksCompanion.insert({
    this.id = const Value.absent(),
    required String documentId,
    required int sectionIndex,
    required String nodeId,
    required String textPreview,
    required DateTime createdAt,
  }) : documentId = Value(documentId),
       sectionIndex = Value(sectionIndex),
       nodeId = Value(nodeId),
       textPreview = Value(textPreview),
       createdAt = Value(createdAt);
  static Insertable<LibraryBookmark> custom({
    Expression<int>? id,
    Expression<String>? documentId,
    Expression<int>? sectionIndex,
    Expression<String>? nodeId,
    Expression<String>? textPreview,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (documentId != null) 'document_id': documentId,
      if (sectionIndex != null) 'section_index': sectionIndex,
      if (nodeId != null) 'node_id': nodeId,
      if (textPreview != null) 'text_preview': textPreview,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  LibraryBookmarksCompanion copyWith({
    Value<int>? id,
    Value<String>? documentId,
    Value<int>? sectionIndex,
    Value<String>? nodeId,
    Value<String>? textPreview,
    Value<DateTime>? createdAt,
  }) {
    return LibraryBookmarksCompanion(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      sectionIndex: sectionIndex ?? this.sectionIndex,
      nodeId: nodeId ?? this.nodeId,
      textPreview: textPreview ?? this.textPreview,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (documentId.present) {
      map['document_id'] = Variable<String>(documentId.value);
    }
    if (sectionIndex.present) {
      map['section_index'] = Variable<int>(sectionIndex.value);
    }
    if (nodeId.present) {
      map['node_id'] = Variable<String>(nodeId.value);
    }
    if (textPreview.present) {
      map['text_preview'] = Variable<String>(textPreview.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LibraryBookmarksCompanion(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('sectionIndex: $sectionIndex, ')
          ..write('nodeId: $nodeId, ')
          ..write('textPreview: $textPreview, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class BookReadingPositions extends Table
    with TableInfo<BookReadingPositions, BookReadingPosition> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  BookReadingPositions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _volumeKeyMeta = const VerificationMeta(
    'volumeKey',
  );
  late final GeneratedColumn<String> volumeKey = GeneratedColumn<String>(
    'volume_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _sectionIndexMeta = const VerificationMeta(
    'sectionIndex',
  );
  late final GeneratedColumn<int> sectionIndex = GeneratedColumn<int>(
    'section_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _sectionIdMeta = const VerificationMeta(
    'sectionId',
  );
  late final GeneratedColumn<String> sectionId = GeneratedColumn<String>(
    'section_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    bookId,
    volumeKey,
    sectionIndex,
    sectionId,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'book_reading_positions';
  @override
  VerificationContext validateIntegrity(
    Insertable<BookReadingPosition> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('volume_key')) {
      context.handle(
        _volumeKeyMeta,
        volumeKey.isAcceptableOrUnknown(data['volume_key']!, _volumeKeyMeta),
      );
    }
    if (data.containsKey('section_index')) {
      context.handle(
        _sectionIndexMeta,
        sectionIndex.isAcceptableOrUnknown(
          data['section_index']!,
          _sectionIndexMeta,
        ),
      );
    }
    if (data.containsKey('section_id')) {
      context.handle(
        _sectionIdMeta,
        sectionId.isAcceptableOrUnknown(data['section_id']!, _sectionIdMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {bookId};
  @override
  BookReadingPosition map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BookReadingPosition(
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      volumeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}volume_key'],
      ),
      sectionIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}section_index'],
      )!,
      sectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}section_id'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  BookReadingPositions createAlias(String alias) {
    return BookReadingPositions(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class BookReadingPosition extends DataClass
    implements Insertable<BookReadingPosition> {
  final String bookId;
  final String? volumeKey;
  final int sectionIndex;
  final String? sectionId;
  final DateTime updatedAt;
  const BookReadingPosition({
    required this.bookId,
    this.volumeKey,
    required this.sectionIndex,
    this.sectionId,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['book_id'] = Variable<String>(bookId);
    if (!nullToAbsent || volumeKey != null) {
      map['volume_key'] = Variable<String>(volumeKey);
    }
    map['section_index'] = Variable<int>(sectionIndex);
    if (!nullToAbsent || sectionId != null) {
      map['section_id'] = Variable<String>(sectionId);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  BookReadingPositionsCompanion toCompanion(bool nullToAbsent) {
    return BookReadingPositionsCompanion(
      bookId: Value(bookId),
      volumeKey: volumeKey == null && nullToAbsent
          ? const Value.absent()
          : Value(volumeKey),
      sectionIndex: Value(sectionIndex),
      sectionId: sectionId == null && nullToAbsent
          ? const Value.absent()
          : Value(sectionId),
      updatedAt: Value(updatedAt),
    );
  }

  factory BookReadingPosition.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BookReadingPosition(
      bookId: serializer.fromJson<String>(json['book_id']),
      volumeKey: serializer.fromJson<String?>(json['volume_key']),
      sectionIndex: serializer.fromJson<int>(json['section_index']),
      sectionId: serializer.fromJson<String?>(json['section_id']),
      updatedAt: serializer.fromJson<DateTime>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'book_id': serializer.toJson<String>(bookId),
      'volume_key': serializer.toJson<String?>(volumeKey),
      'section_index': serializer.toJson<int>(sectionIndex),
      'section_id': serializer.toJson<String?>(sectionId),
      'updated_at': serializer.toJson<DateTime>(updatedAt),
    };
  }

  BookReadingPosition copyWith({
    String? bookId,
    Value<String?> volumeKey = const Value.absent(),
    int? sectionIndex,
    Value<String?> sectionId = const Value.absent(),
    DateTime? updatedAt,
  }) => BookReadingPosition(
    bookId: bookId ?? this.bookId,
    volumeKey: volumeKey.present ? volumeKey.value : this.volumeKey,
    sectionIndex: sectionIndex ?? this.sectionIndex,
    sectionId: sectionId.present ? sectionId.value : this.sectionId,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  BookReadingPosition copyWithCompanion(BookReadingPositionsCompanion data) {
    return BookReadingPosition(
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      volumeKey: data.volumeKey.present ? data.volumeKey.value : this.volumeKey,
      sectionIndex: data.sectionIndex.present
          ? data.sectionIndex.value
          : this.sectionIndex,
      sectionId: data.sectionId.present ? data.sectionId.value : this.sectionId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BookReadingPosition(')
          ..write('bookId: $bookId, ')
          ..write('volumeKey: $volumeKey, ')
          ..write('sectionIndex: $sectionIndex, ')
          ..write('sectionId: $sectionId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(bookId, volumeKey, sectionIndex, sectionId, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BookReadingPosition &&
          other.bookId == this.bookId &&
          other.volumeKey == this.volumeKey &&
          other.sectionIndex == this.sectionIndex &&
          other.sectionId == this.sectionId &&
          other.updatedAt == this.updatedAt);
}

class BookReadingPositionsCompanion
    extends UpdateCompanion<BookReadingPosition> {
  final Value<String> bookId;
  final Value<String?> volumeKey;
  final Value<int> sectionIndex;
  final Value<String?> sectionId;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const BookReadingPositionsCompanion({
    this.bookId = const Value.absent(),
    this.volumeKey = const Value.absent(),
    this.sectionIndex = const Value.absent(),
    this.sectionId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BookReadingPositionsCompanion.insert({
    required String bookId,
    this.volumeKey = const Value.absent(),
    this.sectionIndex = const Value.absent(),
    this.sectionId = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : bookId = Value(bookId),
       updatedAt = Value(updatedAt);
  static Insertable<BookReadingPosition> custom({
    Expression<String>? bookId,
    Expression<String>? volumeKey,
    Expression<int>? sectionIndex,
    Expression<String>? sectionId,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (bookId != null) 'book_id': bookId,
      if (volumeKey != null) 'volume_key': volumeKey,
      if (sectionIndex != null) 'section_index': sectionIndex,
      if (sectionId != null) 'section_id': sectionId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BookReadingPositionsCompanion copyWith({
    Value<String>? bookId,
    Value<String?>? volumeKey,
    Value<int>? sectionIndex,
    Value<String?>? sectionId,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return BookReadingPositionsCompanion(
      bookId: bookId ?? this.bookId,
      volumeKey: volumeKey ?? this.volumeKey,
      sectionIndex: sectionIndex ?? this.sectionIndex,
      sectionId: sectionId ?? this.sectionId,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (volumeKey.present) {
      map['volume_key'] = Variable<String>(volumeKey.value);
    }
    if (sectionIndex.present) {
      map['section_index'] = Variable<int>(sectionIndex.value);
    }
    if (sectionId.present) {
      map['section_id'] = Variable<String>(sectionId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookReadingPositionsCompanion(')
          ..write('bookId: $bookId, ')
          ..write('volumeKey: $volumeKey, ')
          ..write('sectionIndex: $sectionIndex, ')
          ..write('sectionId: $sectionId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LibraryRibbons extends Table
    with TableInfo<LibraryRibbons, LibraryRibbon> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LibraryRibbons(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ribbonIndexMeta = const VerificationMeta(
    'ribbonIndex',
  );
  late final GeneratedColumn<int> ribbonIndex = GeneratedColumn<int>(
    'ribbon_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _volumeKeyMeta = const VerificationMeta(
    'volumeKey',
  );
  late final GeneratedColumn<String> volumeKey = GeneratedColumn<String>(
    'volume_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _sectionIndexMeta = const VerificationMeta(
    'sectionIndex',
  );
  late final GeneratedColumn<int> sectionIndex = GeneratedColumn<int>(
    'section_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sectionIdMeta = const VerificationMeta(
    'sectionId',
  );
  late final GeneratedColumn<String> sectionId = GeneratedColumn<String>(
    'section_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _sectionTitleMeta = const VerificationMeta(
    'sectionTitle',
  );
  late final GeneratedColumn<String> sectionTitle = GeneratedColumn<String>(
    'section_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    bookId,
    ribbonIndex,
    volumeKey,
    sectionIndex,
    sectionId,
    sectionTitle,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'library_ribbons';
  @override
  VerificationContext validateIntegrity(
    Insertable<LibraryRibbon> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('ribbon_index')) {
      context.handle(
        _ribbonIndexMeta,
        ribbonIndex.isAcceptableOrUnknown(
          data['ribbon_index']!,
          _ribbonIndexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ribbonIndexMeta);
    }
    if (data.containsKey('volume_key')) {
      context.handle(
        _volumeKeyMeta,
        volumeKey.isAcceptableOrUnknown(data['volume_key']!, _volumeKeyMeta),
      );
    }
    if (data.containsKey('section_index')) {
      context.handle(
        _sectionIndexMeta,
        sectionIndex.isAcceptableOrUnknown(
          data['section_index']!,
          _sectionIndexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sectionIndexMeta);
    }
    if (data.containsKey('section_id')) {
      context.handle(
        _sectionIdMeta,
        sectionId.isAcceptableOrUnknown(data['section_id']!, _sectionIdMeta),
      );
    }
    if (data.containsKey('section_title')) {
      context.handle(
        _sectionTitleMeta,
        sectionTitle.isAcceptableOrUnknown(
          data['section_title']!,
          _sectionTitleMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {bookId, ribbonIndex};
  @override
  LibraryRibbon map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LibraryRibbon(
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      ribbonIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ribbon_index'],
      )!,
      volumeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}volume_key'],
      ),
      sectionIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}section_index'],
      )!,
      sectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}section_id'],
      ),
      sectionTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}section_title'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  LibraryRibbons createAlias(String alias) {
    return LibraryRibbons(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY (book_id, ribbon_index)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class LibraryRibbon extends DataClass implements Insertable<LibraryRibbon> {
  final String bookId;
  final int ribbonIndex;
  final String? volumeKey;
  final int sectionIndex;
  final String? sectionId;
  final String? sectionTitle;
  final DateTime updatedAt;
  const LibraryRibbon({
    required this.bookId,
    required this.ribbonIndex,
    this.volumeKey,
    required this.sectionIndex,
    this.sectionId,
    this.sectionTitle,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['book_id'] = Variable<String>(bookId);
    map['ribbon_index'] = Variable<int>(ribbonIndex);
    if (!nullToAbsent || volumeKey != null) {
      map['volume_key'] = Variable<String>(volumeKey);
    }
    map['section_index'] = Variable<int>(sectionIndex);
    if (!nullToAbsent || sectionId != null) {
      map['section_id'] = Variable<String>(sectionId);
    }
    if (!nullToAbsent || sectionTitle != null) {
      map['section_title'] = Variable<String>(sectionTitle);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LibraryRibbonsCompanion toCompanion(bool nullToAbsent) {
    return LibraryRibbonsCompanion(
      bookId: Value(bookId),
      ribbonIndex: Value(ribbonIndex),
      volumeKey: volumeKey == null && nullToAbsent
          ? const Value.absent()
          : Value(volumeKey),
      sectionIndex: Value(sectionIndex),
      sectionId: sectionId == null && nullToAbsent
          ? const Value.absent()
          : Value(sectionId),
      sectionTitle: sectionTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(sectionTitle),
      updatedAt: Value(updatedAt),
    );
  }

  factory LibraryRibbon.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LibraryRibbon(
      bookId: serializer.fromJson<String>(json['book_id']),
      ribbonIndex: serializer.fromJson<int>(json['ribbon_index']),
      volumeKey: serializer.fromJson<String?>(json['volume_key']),
      sectionIndex: serializer.fromJson<int>(json['section_index']),
      sectionId: serializer.fromJson<String?>(json['section_id']),
      sectionTitle: serializer.fromJson<String?>(json['section_title']),
      updatedAt: serializer.fromJson<DateTime>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'book_id': serializer.toJson<String>(bookId),
      'ribbon_index': serializer.toJson<int>(ribbonIndex),
      'volume_key': serializer.toJson<String?>(volumeKey),
      'section_index': serializer.toJson<int>(sectionIndex),
      'section_id': serializer.toJson<String?>(sectionId),
      'section_title': serializer.toJson<String?>(sectionTitle),
      'updated_at': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LibraryRibbon copyWith({
    String? bookId,
    int? ribbonIndex,
    Value<String?> volumeKey = const Value.absent(),
    int? sectionIndex,
    Value<String?> sectionId = const Value.absent(),
    Value<String?> sectionTitle = const Value.absent(),
    DateTime? updatedAt,
  }) => LibraryRibbon(
    bookId: bookId ?? this.bookId,
    ribbonIndex: ribbonIndex ?? this.ribbonIndex,
    volumeKey: volumeKey.present ? volumeKey.value : this.volumeKey,
    sectionIndex: sectionIndex ?? this.sectionIndex,
    sectionId: sectionId.present ? sectionId.value : this.sectionId,
    sectionTitle: sectionTitle.present ? sectionTitle.value : this.sectionTitle,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LibraryRibbon copyWithCompanion(LibraryRibbonsCompanion data) {
    return LibraryRibbon(
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      ribbonIndex: data.ribbonIndex.present
          ? data.ribbonIndex.value
          : this.ribbonIndex,
      volumeKey: data.volumeKey.present ? data.volumeKey.value : this.volumeKey,
      sectionIndex: data.sectionIndex.present
          ? data.sectionIndex.value
          : this.sectionIndex,
      sectionId: data.sectionId.present ? data.sectionId.value : this.sectionId,
      sectionTitle: data.sectionTitle.present
          ? data.sectionTitle.value
          : this.sectionTitle,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LibraryRibbon(')
          ..write('bookId: $bookId, ')
          ..write('ribbonIndex: $ribbonIndex, ')
          ..write('volumeKey: $volumeKey, ')
          ..write('sectionIndex: $sectionIndex, ')
          ..write('sectionId: $sectionId, ')
          ..write('sectionTitle: $sectionTitle, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    bookId,
    ribbonIndex,
    volumeKey,
    sectionIndex,
    sectionId,
    sectionTitle,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LibraryRibbon &&
          other.bookId == this.bookId &&
          other.ribbonIndex == this.ribbonIndex &&
          other.volumeKey == this.volumeKey &&
          other.sectionIndex == this.sectionIndex &&
          other.sectionId == this.sectionId &&
          other.sectionTitle == this.sectionTitle &&
          other.updatedAt == this.updatedAt);
}

class LibraryRibbonsCompanion extends UpdateCompanion<LibraryRibbon> {
  final Value<String> bookId;
  final Value<int> ribbonIndex;
  final Value<String?> volumeKey;
  final Value<int> sectionIndex;
  final Value<String?> sectionId;
  final Value<String?> sectionTitle;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LibraryRibbonsCompanion({
    this.bookId = const Value.absent(),
    this.ribbonIndex = const Value.absent(),
    this.volumeKey = const Value.absent(),
    this.sectionIndex = const Value.absent(),
    this.sectionId = const Value.absent(),
    this.sectionTitle = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LibraryRibbonsCompanion.insert({
    required String bookId,
    required int ribbonIndex,
    this.volumeKey = const Value.absent(),
    required int sectionIndex,
    this.sectionId = const Value.absent(),
    this.sectionTitle = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : bookId = Value(bookId),
       ribbonIndex = Value(ribbonIndex),
       sectionIndex = Value(sectionIndex),
       updatedAt = Value(updatedAt);
  static Insertable<LibraryRibbon> custom({
    Expression<String>? bookId,
    Expression<int>? ribbonIndex,
    Expression<String>? volumeKey,
    Expression<int>? sectionIndex,
    Expression<String>? sectionId,
    Expression<String>? sectionTitle,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (bookId != null) 'book_id': bookId,
      if (ribbonIndex != null) 'ribbon_index': ribbonIndex,
      if (volumeKey != null) 'volume_key': volumeKey,
      if (sectionIndex != null) 'section_index': sectionIndex,
      if (sectionId != null) 'section_id': sectionId,
      if (sectionTitle != null) 'section_title': sectionTitle,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LibraryRibbonsCompanion copyWith({
    Value<String>? bookId,
    Value<int>? ribbonIndex,
    Value<String?>? volumeKey,
    Value<int>? sectionIndex,
    Value<String?>? sectionId,
    Value<String?>? sectionTitle,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return LibraryRibbonsCompanion(
      bookId: bookId ?? this.bookId,
      ribbonIndex: ribbonIndex ?? this.ribbonIndex,
      volumeKey: volumeKey ?? this.volumeKey,
      sectionIndex: sectionIndex ?? this.sectionIndex,
      sectionId: sectionId ?? this.sectionId,
      sectionTitle: sectionTitle ?? this.sectionTitle,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (ribbonIndex.present) {
      map['ribbon_index'] = Variable<int>(ribbonIndex.value);
    }
    if (volumeKey.present) {
      map['volume_key'] = Variable<String>(volumeKey.value);
    }
    if (sectionIndex.present) {
      map['section_index'] = Variable<int>(sectionIndex.value);
    }
    if (sectionId.present) {
      map['section_id'] = Variable<String>(sectionId.value);
    }
    if (sectionTitle.present) {
      map['section_title'] = Variable<String>(sectionTitle.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LibraryRibbonsCompanion(')
          ..write('bookId: $bookId, ')
          ..write('ribbonIndex: $ribbonIndex, ')
          ..write('volumeKey: $volumeKey, ')
          ..write('sectionIndex: $sectionIndex, ')
          ..write('sectionId: $sectionId, ')
          ..write('sectionTitle: $sectionTitle, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LibraryDeskBooks extends Table
    with TableInfo<LibraryDeskBooks, LibraryDeskBook> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LibraryDeskBooks(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [bookId, addedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'library_desk_books';
  @override
  VerificationContext validateIntegrity(
    Insertable<LibraryDeskBook> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {bookId};
  @override
  LibraryDeskBook map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LibraryDeskBook(
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
    );
  }

  @override
  LibraryDeskBooks createAlias(String alias) {
    return LibraryDeskBooks(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LibraryDeskBook extends DataClass implements Insertable<LibraryDeskBook> {
  final String bookId;
  final DateTime addedAt;
  const LibraryDeskBook({required this.bookId, required this.addedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['book_id'] = Variable<String>(bookId);
    map['added_at'] = Variable<DateTime>(addedAt);
    return map;
  }

  LibraryDeskBooksCompanion toCompanion(bool nullToAbsent) {
    return LibraryDeskBooksCompanion(
      bookId: Value(bookId),
      addedAt: Value(addedAt),
    );
  }

  factory LibraryDeskBook.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LibraryDeskBook(
      bookId: serializer.fromJson<String>(json['book_id']),
      addedAt: serializer.fromJson<DateTime>(json['added_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'book_id': serializer.toJson<String>(bookId),
      'added_at': serializer.toJson<DateTime>(addedAt),
    };
  }

  LibraryDeskBook copyWith({String? bookId, DateTime? addedAt}) =>
      LibraryDeskBook(
        bookId: bookId ?? this.bookId,
        addedAt: addedAt ?? this.addedAt,
      );
  LibraryDeskBook copyWithCompanion(LibraryDeskBooksCompanion data) {
    return LibraryDeskBook(
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LibraryDeskBook(')
          ..write('bookId: $bookId, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(bookId, addedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LibraryDeskBook &&
          other.bookId == this.bookId &&
          other.addedAt == this.addedAt);
}

class LibraryDeskBooksCompanion extends UpdateCompanion<LibraryDeskBook> {
  final Value<String> bookId;
  final Value<DateTime> addedAt;
  final Value<int> rowid;
  const LibraryDeskBooksCompanion({
    this.bookId = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LibraryDeskBooksCompanion.insert({
    required String bookId,
    required DateTime addedAt,
    this.rowid = const Value.absent(),
  }) : bookId = Value(bookId),
       addedAt = Value(addedAt);
  static Insertable<LibraryDeskBook> custom({
    Expression<String>? bookId,
    Expression<DateTime>? addedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (bookId != null) 'book_id': bookId,
      if (addedAt != null) 'added_at': addedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LibraryDeskBooksCompanion copyWith({
    Value<String>? bookId,
    Value<DateTime>? addedAt,
    Value<int>? rowid,
  }) {
    return LibraryDeskBooksCompanion(
      bookId: bookId ?? this.bookId,
      addedAt: addedAt ?? this.addedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LibraryDeskBooksCompanion(')
          ..write('bookId: $bookId, ')
          ..write('addedAt: $addedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class NovenaTrackers extends Table
    with TableInfo<NovenaTrackers, NovenaTracker> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  NovenaTrackers(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _novenaIdMeta = const VerificationMeta(
    'novenaId',
  );
  late final GeneratedColumn<String> novenaId = GeneratedColumn<String>(
    'novena_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _intentionMeta = const VerificationMeta(
    'intention',
  );
  late final GeneratedColumn<String> intention = GeneratedColumn<String>(
    'intention',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _completedDaysMeta = const VerificationMeta(
    'completedDays',
  );
  late final GeneratedColumn<String> completedDays = GeneratedColumn<String>(
    'completed_days',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _currentDayMeta = const VerificationMeta(
    'currentDay',
  );
  late final GeneratedColumn<int> currentDay = GeneratedColumn<int>(
    'current_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    novenaId,
    intention,
    completedDays,
    currentDay,
    startedAt,
    updatedAt,
    completedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'novena_trackers';
  @override
  VerificationContext validateIntegrity(
    Insertable<NovenaTracker> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('novena_id')) {
      context.handle(
        _novenaIdMeta,
        novenaId.isAcceptableOrUnknown(data['novena_id']!, _novenaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_novenaIdMeta);
    }
    if (data.containsKey('intention')) {
      context.handle(
        _intentionMeta,
        intention.isAcceptableOrUnknown(data['intention']!, _intentionMeta),
      );
    }
    if (data.containsKey('completed_days')) {
      context.handle(
        _completedDaysMeta,
        completedDays.isAcceptableOrUnknown(
          data['completed_days']!,
          _completedDaysMeta,
        ),
      );
    }
    if (data.containsKey('current_day')) {
      context.handle(
        _currentDayMeta,
        currentDay.isAcceptableOrUnknown(data['current_day']!, _currentDayMeta),
      );
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {novenaId};
  @override
  NovenaTracker map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NovenaTracker(
      novenaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}novena_id'],
      )!,
      intention: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}intention'],
      )!,
      completedDays: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}completed_days'],
      )!,
      currentDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_day'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
    );
  }

  @override
  NovenaTrackers createAlias(String alias) {
    return NovenaTrackers(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class NovenaTracker extends DataClass implements Insertable<NovenaTracker> {
  final String novenaId;
  final String intention;
  final String completedDays;
  final int currentDay;
  final DateTime startedAt;
  final DateTime updatedAt;
  final DateTime? completedAt;
  const NovenaTracker({
    required this.novenaId,
    required this.intention,
    required this.completedDays,
    required this.currentDay,
    required this.startedAt,
    required this.updatedAt,
    this.completedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['novena_id'] = Variable<String>(novenaId);
    map['intention'] = Variable<String>(intention);
    map['completed_days'] = Variable<String>(completedDays);
    map['current_day'] = Variable<int>(currentDay);
    map['started_at'] = Variable<DateTime>(startedAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    return map;
  }

  NovenaTrackersCompanion toCompanion(bool nullToAbsent) {
    return NovenaTrackersCompanion(
      novenaId: Value(novenaId),
      intention: Value(intention),
      completedDays: Value(completedDays),
      currentDay: Value(currentDay),
      startedAt: Value(startedAt),
      updatedAt: Value(updatedAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
    );
  }

  factory NovenaTracker.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NovenaTracker(
      novenaId: serializer.fromJson<String>(json['novena_id']),
      intention: serializer.fromJson<String>(json['intention']),
      completedDays: serializer.fromJson<String>(json['completed_days']),
      currentDay: serializer.fromJson<int>(json['current_day']),
      startedAt: serializer.fromJson<DateTime>(json['started_at']),
      updatedAt: serializer.fromJson<DateTime>(json['updated_at']),
      completedAt: serializer.fromJson<DateTime?>(json['completed_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'novena_id': serializer.toJson<String>(novenaId),
      'intention': serializer.toJson<String>(intention),
      'completed_days': serializer.toJson<String>(completedDays),
      'current_day': serializer.toJson<int>(currentDay),
      'started_at': serializer.toJson<DateTime>(startedAt),
      'updated_at': serializer.toJson<DateTime>(updatedAt),
      'completed_at': serializer.toJson<DateTime?>(completedAt),
    };
  }

  NovenaTracker copyWith({
    String? novenaId,
    String? intention,
    String? completedDays,
    int? currentDay,
    DateTime? startedAt,
    DateTime? updatedAt,
    Value<DateTime?> completedAt = const Value.absent(),
  }) => NovenaTracker(
    novenaId: novenaId ?? this.novenaId,
    intention: intention ?? this.intention,
    completedDays: completedDays ?? this.completedDays,
    currentDay: currentDay ?? this.currentDay,
    startedAt: startedAt ?? this.startedAt,
    updatedAt: updatedAt ?? this.updatedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
  );
  NovenaTracker copyWithCompanion(NovenaTrackersCompanion data) {
    return NovenaTracker(
      novenaId: data.novenaId.present ? data.novenaId.value : this.novenaId,
      intention: data.intention.present ? data.intention.value : this.intention,
      completedDays: data.completedDays.present
          ? data.completedDays.value
          : this.completedDays,
      currentDay: data.currentDay.present
          ? data.currentDay.value
          : this.currentDay,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NovenaTracker(')
          ..write('novenaId: $novenaId, ')
          ..write('intention: $intention, ')
          ..write('completedDays: $completedDays, ')
          ..write('currentDay: $currentDay, ')
          ..write('startedAt: $startedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('completedAt: $completedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    novenaId,
    intention,
    completedDays,
    currentDay,
    startedAt,
    updatedAt,
    completedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NovenaTracker &&
          other.novenaId == this.novenaId &&
          other.intention == this.intention &&
          other.completedDays == this.completedDays &&
          other.currentDay == this.currentDay &&
          other.startedAt == this.startedAt &&
          other.updatedAt == this.updatedAt &&
          other.completedAt == this.completedAt);
}

class NovenaTrackersCompanion extends UpdateCompanion<NovenaTracker> {
  final Value<String> novenaId;
  final Value<String> intention;
  final Value<String> completedDays;
  final Value<int> currentDay;
  final Value<DateTime> startedAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> completedAt;
  final Value<int> rowid;
  const NovenaTrackersCompanion({
    this.novenaId = const Value.absent(),
    this.intention = const Value.absent(),
    this.completedDays = const Value.absent(),
    this.currentDay = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NovenaTrackersCompanion.insert({
    required String novenaId,
    this.intention = const Value.absent(),
    this.completedDays = const Value.absent(),
    this.currentDay = const Value.absent(),
    required DateTime startedAt,
    required DateTime updatedAt,
    this.completedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : novenaId = Value(novenaId),
       startedAt = Value(startedAt),
       updatedAt = Value(updatedAt);
  static Insertable<NovenaTracker> custom({
    Expression<String>? novenaId,
    Expression<String>? intention,
    Expression<String>? completedDays,
    Expression<int>? currentDay,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? completedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (novenaId != null) 'novena_id': novenaId,
      if (intention != null) 'intention': intention,
      if (completedDays != null) 'completed_days': completedDays,
      if (currentDay != null) 'current_day': currentDay,
      if (startedAt != null) 'started_at': startedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NovenaTrackersCompanion copyWith({
    Value<String>? novenaId,
    Value<String>? intention,
    Value<String>? completedDays,
    Value<int>? currentDay,
    Value<DateTime>? startedAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? completedAt,
    Value<int>? rowid,
  }) {
    return NovenaTrackersCompanion(
      novenaId: novenaId ?? this.novenaId,
      intention: intention ?? this.intention,
      completedDays: completedDays ?? this.completedDays,
      currentDay: currentDay ?? this.currentDay,
      startedAt: startedAt ?? this.startedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (novenaId.present) {
      map['novena_id'] = Variable<String>(novenaId.value);
    }
    if (intention.present) {
      map['intention'] = Variable<String>(intention.value);
    }
    if (completedDays.present) {
      map['completed_days'] = Variable<String>(completedDays.value);
    }
    if (currentDay.present) {
      map['current_day'] = Variable<int>(currentDay.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NovenaTrackersCompanion(')
          ..write('novenaId: $novenaId, ')
          ..write('intention: $intention, ')
          ..write('completedDays: $completedDays, ')
          ..write('currentDay: $currentDay, ')
          ..write('startedAt: $startedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ConscienceDrafts extends Table
    with TableInfo<ConscienceDrafts, ConscienceDraft> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ConscienceDrafts(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _guideIdMeta = const VerificationMeta(
    'guideId',
  );
  late final GeneratedColumn<String> guideId = GeneratedColumn<String>(
    'guide_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'ten_commandments\'',
    defaultValue: const CustomExpression('\'ten_commandments\''),
  );
  static const VerificationMeta _timeSinceConfessionMeta =
      const VerificationMeta('timeSinceConfession');
  late final GeneratedColumn<String> timeSinceConfession =
      GeneratedColumn<String>(
        'time_since_confession',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: 'NOT NULL DEFAULT \'\'',
        defaultValue: const CustomExpression('\'\''),
      );
  static const VerificationMeta _responsesJsonMeta = const VerificationMeta(
    'responsesJson',
  );
  late final GeneratedColumn<String> responsesJson = GeneratedColumn<String>(
    'responses_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'{}\'',
    defaultValue: const CustomExpression('\'{}\''),
  );
  static const VerificationMeta _customItemsJsonMeta = const VerificationMeta(
    'customItemsJson',
  );
  late final GeneratedColumn<String> customItemsJson = GeneratedColumn<String>(
    'custom_items_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'[]\'',
    defaultValue: const CustomExpression('\'[]\''),
  );
  static const VerificationMeta _penanceNoteMeta = const VerificationMeta(
    'penanceNote',
  );
  late final GeneratedColumn<String> penanceNote = GeneratedColumn<String>(
    'penance_note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    guideId,
    timeSinceConfession,
    responsesJson,
    customItemsJson,
    penanceNote,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conscience_drafts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConscienceDraft> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('guide_id')) {
      context.handle(
        _guideIdMeta,
        guideId.isAcceptableOrUnknown(data['guide_id']!, _guideIdMeta),
      );
    }
    if (data.containsKey('time_since_confession')) {
      context.handle(
        _timeSinceConfessionMeta,
        timeSinceConfession.isAcceptableOrUnknown(
          data['time_since_confession']!,
          _timeSinceConfessionMeta,
        ),
      );
    }
    if (data.containsKey('responses_json')) {
      context.handle(
        _responsesJsonMeta,
        responsesJson.isAcceptableOrUnknown(
          data['responses_json']!,
          _responsesJsonMeta,
        ),
      );
    }
    if (data.containsKey('custom_items_json')) {
      context.handle(
        _customItemsJsonMeta,
        customItemsJson.isAcceptableOrUnknown(
          data['custom_items_json']!,
          _customItemsJsonMeta,
        ),
      );
    }
    if (data.containsKey('penance_note')) {
      context.handle(
        _penanceNoteMeta,
        penanceNote.isAcceptableOrUnknown(
          data['penance_note']!,
          _penanceNoteMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ConscienceDraft map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConscienceDraft(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      guideId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}guide_id'],
      )!,
      timeSinceConfession: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time_since_confession'],
      )!,
      responsesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}responses_json'],
      )!,
      customItemsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}custom_items_json'],
      )!,
      penanceNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}penance_note'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  ConscienceDrafts createAlias(String alias) {
    return ConscienceDrafts(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ConscienceDraft extends DataClass implements Insertable<ConscienceDraft> {
  final int id;
  final String guideId;
  final String timeSinceConfession;
  final String responsesJson;
  final String customItemsJson;
  final String penanceNote;
  final DateTime updatedAt;
  const ConscienceDraft({
    required this.id,
    required this.guideId,
    required this.timeSinceConfession,
    required this.responsesJson,
    required this.customItemsJson,
    required this.penanceNote,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['guide_id'] = Variable<String>(guideId);
    map['time_since_confession'] = Variable<String>(timeSinceConfession);
    map['responses_json'] = Variable<String>(responsesJson);
    map['custom_items_json'] = Variable<String>(customItemsJson);
    map['penance_note'] = Variable<String>(penanceNote);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ConscienceDraftsCompanion toCompanion(bool nullToAbsent) {
    return ConscienceDraftsCompanion(
      id: Value(id),
      guideId: Value(guideId),
      timeSinceConfession: Value(timeSinceConfession),
      responsesJson: Value(responsesJson),
      customItemsJson: Value(customItemsJson),
      penanceNote: Value(penanceNote),
      updatedAt: Value(updatedAt),
    );
  }

  factory ConscienceDraft.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConscienceDraft(
      id: serializer.fromJson<int>(json['id']),
      guideId: serializer.fromJson<String>(json['guide_id']),
      timeSinceConfession: serializer.fromJson<String>(
        json['time_since_confession'],
      ),
      responsesJson: serializer.fromJson<String>(json['responses_json']),
      customItemsJson: serializer.fromJson<String>(json['custom_items_json']),
      penanceNote: serializer.fromJson<String>(json['penance_note']),
      updatedAt: serializer.fromJson<DateTime>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'guide_id': serializer.toJson<String>(guideId),
      'time_since_confession': serializer.toJson<String>(timeSinceConfession),
      'responses_json': serializer.toJson<String>(responsesJson),
      'custom_items_json': serializer.toJson<String>(customItemsJson),
      'penance_note': serializer.toJson<String>(penanceNote),
      'updated_at': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ConscienceDraft copyWith({
    int? id,
    String? guideId,
    String? timeSinceConfession,
    String? responsesJson,
    String? customItemsJson,
    String? penanceNote,
    DateTime? updatedAt,
  }) => ConscienceDraft(
    id: id ?? this.id,
    guideId: guideId ?? this.guideId,
    timeSinceConfession: timeSinceConfession ?? this.timeSinceConfession,
    responsesJson: responsesJson ?? this.responsesJson,
    customItemsJson: customItemsJson ?? this.customItemsJson,
    penanceNote: penanceNote ?? this.penanceNote,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ConscienceDraft copyWithCompanion(ConscienceDraftsCompanion data) {
    return ConscienceDraft(
      id: data.id.present ? data.id.value : this.id,
      guideId: data.guideId.present ? data.guideId.value : this.guideId,
      timeSinceConfession: data.timeSinceConfession.present
          ? data.timeSinceConfession.value
          : this.timeSinceConfession,
      responsesJson: data.responsesJson.present
          ? data.responsesJson.value
          : this.responsesJson,
      customItemsJson: data.customItemsJson.present
          ? data.customItemsJson.value
          : this.customItemsJson,
      penanceNote: data.penanceNote.present
          ? data.penanceNote.value
          : this.penanceNote,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConscienceDraft(')
          ..write('id: $id, ')
          ..write('guideId: $guideId, ')
          ..write('timeSinceConfession: $timeSinceConfession, ')
          ..write('responsesJson: $responsesJson, ')
          ..write('customItemsJson: $customItemsJson, ')
          ..write('penanceNote: $penanceNote, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    guideId,
    timeSinceConfession,
    responsesJson,
    customItemsJson,
    penanceNote,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConscienceDraft &&
          other.id == this.id &&
          other.guideId == this.guideId &&
          other.timeSinceConfession == this.timeSinceConfession &&
          other.responsesJson == this.responsesJson &&
          other.customItemsJson == this.customItemsJson &&
          other.penanceNote == this.penanceNote &&
          other.updatedAt == this.updatedAt);
}

class ConscienceDraftsCompanion extends UpdateCompanion<ConscienceDraft> {
  final Value<int> id;
  final Value<String> guideId;
  final Value<String> timeSinceConfession;
  final Value<String> responsesJson;
  final Value<String> customItemsJson;
  final Value<String> penanceNote;
  final Value<DateTime> updatedAt;
  const ConscienceDraftsCompanion({
    this.id = const Value.absent(),
    this.guideId = const Value.absent(),
    this.timeSinceConfession = const Value.absent(),
    this.responsesJson = const Value.absent(),
    this.customItemsJson = const Value.absent(),
    this.penanceNote = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ConscienceDraftsCompanion.insert({
    this.id = const Value.absent(),
    this.guideId = const Value.absent(),
    this.timeSinceConfession = const Value.absent(),
    this.responsesJson = const Value.absent(),
    this.customItemsJson = const Value.absent(),
    this.penanceNote = const Value.absent(),
    required DateTime updatedAt,
  }) : updatedAt = Value(updatedAt);
  static Insertable<ConscienceDraft> custom({
    Expression<int>? id,
    Expression<String>? guideId,
    Expression<String>? timeSinceConfession,
    Expression<String>? responsesJson,
    Expression<String>? customItemsJson,
    Expression<String>? penanceNote,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (guideId != null) 'guide_id': guideId,
      if (timeSinceConfession != null)
        'time_since_confession': timeSinceConfession,
      if (responsesJson != null) 'responses_json': responsesJson,
      if (customItemsJson != null) 'custom_items_json': customItemsJson,
      if (penanceNote != null) 'penance_note': penanceNote,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ConscienceDraftsCompanion copyWith({
    Value<int>? id,
    Value<String>? guideId,
    Value<String>? timeSinceConfession,
    Value<String>? responsesJson,
    Value<String>? customItemsJson,
    Value<String>? penanceNote,
    Value<DateTime>? updatedAt,
  }) {
    return ConscienceDraftsCompanion(
      id: id ?? this.id,
      guideId: guideId ?? this.guideId,
      timeSinceConfession: timeSinceConfession ?? this.timeSinceConfession,
      responsesJson: responsesJson ?? this.responsesJson,
      customItemsJson: customItemsJson ?? this.customItemsJson,
      penanceNote: penanceNote ?? this.penanceNote,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (guideId.present) {
      map['guide_id'] = Variable<String>(guideId.value);
    }
    if (timeSinceConfession.present) {
      map['time_since_confession'] = Variable<String>(
        timeSinceConfession.value,
      );
    }
    if (responsesJson.present) {
      map['responses_json'] = Variable<String>(responsesJson.value);
    }
    if (customItemsJson.present) {
      map['custom_items_json'] = Variable<String>(customItemsJson.value);
    }
    if (penanceNote.present) {
      map['penance_note'] = Variable<String>(penanceNote.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConscienceDraftsCompanion(')
          ..write('id: $id, ')
          ..write('guideId: $guideId, ')
          ..write('timeSinceConfession: $timeSinceConfession, ')
          ..write('responsesJson: $responsesJson, ')
          ..write('customItemsJson: $customItemsJson, ')
          ..write('penanceNote: $penanceNote, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $PrayersTable extends Prayers with TableInfo<$PrayersTable, Prayer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PrayersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _isarIdMeta = const VerificationMeta('isarId');
  @override
  late final GeneratedColumn<int> isarId = GeneratedColumn<int>(
    'isar_id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _prayerIdMeta = const VerificationMeta(
    'prayerId',
  );
  @override
  late final GeneratedColumn<String> prayerId = GeneratedColumn<String>(
    'prayer_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _defaultTitleMeta = const VerificationMeta(
    'defaultTitle',
  );
  @override
  late final GeneratedColumn<String> defaultTitle = GeneratedColumn<String>(
    'default_title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _defaultOrderMeta = const VerificationMeta(
    'defaultOrder',
  );
  @override
  late final GeneratedColumn<int> defaultOrder = GeneratedColumn<int>(
    'default_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hasAmenMeta = const VerificationMeta(
    'hasAmen',
  );
  @override
  late final GeneratedColumn<bool> hasAmen = GeneratedColumn<bool>(
    'has_amen',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_amen" IN (0, 1))',
    ),
  );
  static const VerificationMeta _hashMeta = const VerificationMeta('hash');
  @override
  late final GeneratedColumn<String> hash = GeneratedColumn<String>(
    'hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<
    List<LocalizedTranslations>?,
    String
  >
  localizedTranslations =
      GeneratedColumn<String>(
        'localized_translations',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<List<LocalizedTranslations>?>(
        $PrayersTable.$converterlocalizedTranslations,
      );
  @override
  List<GeneratedColumn> get $columns => [
    isarId,
    prayerId,
    defaultTitle,
    category,
    defaultOrder,
    hasAmen,
    hash,
    localizedTranslations,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'prayers';
  @override
  VerificationContext validateIntegrity(
    Insertable<Prayer> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('isar_id')) {
      context.handle(
        _isarIdMeta,
        isarId.isAcceptableOrUnknown(data['isar_id']!, _isarIdMeta),
      );
    }
    if (data.containsKey('prayer_id')) {
      context.handle(
        _prayerIdMeta,
        prayerId.isAcceptableOrUnknown(data['prayer_id']!, _prayerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_prayerIdMeta);
    }
    if (data.containsKey('default_title')) {
      context.handle(
        _defaultTitleMeta,
        defaultTitle.isAcceptableOrUnknown(
          data['default_title']!,
          _defaultTitleMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_defaultTitleMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('default_order')) {
      context.handle(
        _defaultOrderMeta,
        defaultOrder.isAcceptableOrUnknown(
          data['default_order']!,
          _defaultOrderMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_defaultOrderMeta);
    }
    if (data.containsKey('has_amen')) {
      context.handle(
        _hasAmenMeta,
        hasAmen.isAcceptableOrUnknown(data['has_amen']!, _hasAmenMeta),
      );
    } else if (isInserting) {
      context.missing(_hasAmenMeta);
    }
    if (data.containsKey('hash')) {
      context.handle(
        _hashMeta,
        hash.isAcceptableOrUnknown(data['hash']!, _hashMeta),
      );
    } else if (isInserting) {
      context.missing(_hashMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {isarId};
  @override
  Prayer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Prayer(
      isarId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}isar_id'],
      )!,
      prayerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prayer_id'],
      )!,
      defaultTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_title'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      defaultOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}default_order'],
      )!,
      hasAmen: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_amen'],
      )!,
      hash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hash'],
      )!,
      localizedTranslations: $PrayersTable.$converterlocalizedTranslations
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.string,
              data['${effectivePrefix}localized_translations'],
            ),
          ),
    );
  }

  @override
  $PrayersTable createAlias(String alias) {
    return $PrayersTable(attachedDatabase, alias);
  }

  static TypeConverter<List<LocalizedTranslations>?, String?>
  $converterlocalizedTranslations = NullAwareTypeConverter.wrap(
    const LocalizedTranslationsConverter(),
  );
}

class PrayersCompanion extends UpdateCompanion<Prayer> {
  final Value<int> isarId;
  final Value<String> prayerId;
  final Value<String> defaultTitle;
  final Value<String> category;
  final Value<int> defaultOrder;
  final Value<bool> hasAmen;
  final Value<String> hash;
  final Value<List<LocalizedTranslations>?> localizedTranslations;
  const PrayersCompanion({
    this.isarId = const Value.absent(),
    this.prayerId = const Value.absent(),
    this.defaultTitle = const Value.absent(),
    this.category = const Value.absent(),
    this.defaultOrder = const Value.absent(),
    this.hasAmen = const Value.absent(),
    this.hash = const Value.absent(),
    this.localizedTranslations = const Value.absent(),
  });
  PrayersCompanion.insert({
    this.isarId = const Value.absent(),
    required String prayerId,
    required String defaultTitle,
    required String category,
    required int defaultOrder,
    required bool hasAmen,
    required String hash,
    this.localizedTranslations = const Value.absent(),
  }) : prayerId = Value(prayerId),
       defaultTitle = Value(defaultTitle),
       category = Value(category),
       defaultOrder = Value(defaultOrder),
       hasAmen = Value(hasAmen),
       hash = Value(hash);
  static Insertable<Prayer> custom({
    Expression<int>? isarId,
    Expression<String>? prayerId,
    Expression<String>? defaultTitle,
    Expression<String>? category,
    Expression<int>? defaultOrder,
    Expression<bool>? hasAmen,
    Expression<String>? hash,
    Expression<String>? localizedTranslations,
  }) {
    return RawValuesInsertable({
      if (isarId != null) 'isar_id': isarId,
      if (prayerId != null) 'prayer_id': prayerId,
      if (defaultTitle != null) 'default_title': defaultTitle,
      if (category != null) 'category': category,
      if (defaultOrder != null) 'default_order': defaultOrder,
      if (hasAmen != null) 'has_amen': hasAmen,
      if (hash != null) 'hash': hash,
      if (localizedTranslations != null)
        'localized_translations': localizedTranslations,
    });
  }

  PrayersCompanion copyWith({
    Value<int>? isarId,
    Value<String>? prayerId,
    Value<String>? defaultTitle,
    Value<String>? category,
    Value<int>? defaultOrder,
    Value<bool>? hasAmen,
    Value<String>? hash,
    Value<List<LocalizedTranslations>?>? localizedTranslations,
  }) {
    return PrayersCompanion(
      isarId: isarId ?? this.isarId,
      prayerId: prayerId ?? this.prayerId,
      defaultTitle: defaultTitle ?? this.defaultTitle,
      category: category ?? this.category,
      defaultOrder: defaultOrder ?? this.defaultOrder,
      hasAmen: hasAmen ?? this.hasAmen,
      hash: hash ?? this.hash,
      localizedTranslations:
          localizedTranslations ?? this.localizedTranslations,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (isarId.present) {
      map['isar_id'] = Variable<int>(isarId.value);
    }
    if (prayerId.present) {
      map['prayer_id'] = Variable<String>(prayerId.value);
    }
    if (defaultTitle.present) {
      map['default_title'] = Variable<String>(defaultTitle.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (defaultOrder.present) {
      map['default_order'] = Variable<int>(defaultOrder.value);
    }
    if (hasAmen.present) {
      map['has_amen'] = Variable<bool>(hasAmen.value);
    }
    if (hash.present) {
      map['hash'] = Variable<String>(hash.value);
    }
    if (localizedTranslations.present) {
      map['localized_translations'] = Variable<String>(
        $PrayersTable.$converterlocalizedTranslations.toSql(
          localizedTranslations.value,
        ),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PrayersCompanion(')
          ..write('isarId: $isarId, ')
          ..write('prayerId: $prayerId, ')
          ..write('defaultTitle: $defaultTitle, ')
          ..write('category: $category, ')
          ..write('defaultOrder: $defaultOrder, ')
          ..write('hasAmen: $hasAmen, ')
          ..write('hash: $hash, ')
          ..write('localizedTranslations: $localizedTranslations')
          ..write(')'))
        .toString();
  }
}

class $UserSettingsTableTable extends UserSettingsTable
    with TableInfo<$UserSettingsTableTable, UserSettings> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserSettingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _primaryLanguageCodeMeta =
      const VerificationMeta('primaryLanguageCode');
  @override
  late final GeneratedColumn<String> primaryLanguageCode =
      GeneratedColumn<String>(
        'primary_language_code',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _compareLanguageCodeMeta =
      const VerificationMeta('compareLanguageCode');
  @override
  late final GeneratedColumn<String> compareLanguageCode =
      GeneratedColumn<String>(
        'compare_language_code',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _primaryBibleTranslationMeta =
      const VerificationMeta('primaryBibleTranslation');
  @override
  late final GeneratedColumn<String> primaryBibleTranslation =
      GeneratedColumn<String>(
        'primary_bible_translation',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _compareBibleTranslationMeta =
      const VerificationMeta('compareBibleTranslation');
  @override
  late final GeneratedColumn<String> compareBibleTranslation =
      GeneratedColumn<String>(
        'compare_bible_translation',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  @override
  late final GeneratedColumnWithTypeConverter<
    List<PrayerVersionPreference>?,
    String
  >
  preferredVersions =
      GeneratedColumn<String>(
        'preferred_versions',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<List<PrayerVersionPreference>?>(
        $UserSettingsTableTable.$converterpreferredVersions,
      );
  static const VerificationMeta _hapticsEnabledMeta = const VerificationMeta(
    'hapticsEnabled',
  );
  @override
  late final GeneratedColumn<bool> hapticsEnabled = GeneratedColumn<bool>(
    'haptics_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("haptics_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _appThemeModeCodeMeta = const VerificationMeta(
    'appThemeModeCode',
  );
  @override
  late final GeneratedColumn<String> appThemeModeCode = GeneratedColumn<String>(
    'app_theme_mode_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('marian_blue'),
  );
  static const VerificationMeta _sundayNotificationsEnabledMeta =
      const VerificationMeta('sundayNotificationsEnabled');
  @override
  late final GeneratedColumn<bool> sundayNotificationsEnabled =
      GeneratedColumn<bool>(
        'sunday_notifications_enabled',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("sunday_notifications_enabled" IN (0, 1))',
        ),
        defaultValue: const Constant(true),
      );
  static const VerificationMeta _showBibleTranslationSelectorsMeta =
      const VerificationMeta('showBibleTranslationSelectors');
  @override
  late final GeneratedColumn<bool> showBibleTranslationSelectors =
      GeneratedColumn<bool>(
        'show_bible_translation_selectors',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("show_bible_translation_selectors" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  static const VerificationMeta _bibleNumberingSystemCodeMeta =
      const VerificationMeta('bibleNumberingSystemCode');
  @override
  late final GeneratedColumn<String> bibleNumberingSystemCode =
      GeneratedColumn<String>(
        'bible_numbering_system_code',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('vulgate'),
      );
  static const VerificationMeta _prayerCatalogVersionMeta =
      const VerificationMeta('prayerCatalogVersion');
  @override
  late final GeneratedColumn<int> prayerCatalogVersion = GeneratedColumn<int>(
    'prayer_catalog_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastBibleBookNumberMeta =
      const VerificationMeta('lastBibleBookNumber');
  @override
  late final GeneratedColumn<int> lastBibleBookNumber = GeneratedColumn<int>(
    'last_bible_book_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _lastBibleChapterMeta = const VerificationMeta(
    'lastBibleChapter',
  );
  @override
  late final GeneratedColumn<int> lastBibleChapter = GeneratedColumn<int>(
    'last_bible_chapter',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _missalReadingsOnlyMeta =
      const VerificationMeta('missalReadingsOnly');
  @override
  late final GeneratedColumn<bool> missalReadingsOnly = GeneratedColumn<bool>(
    'missal_readings_only',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("missal_readings_only" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>?, String>
  missalHiddenPrayers =
      GeneratedColumn<String>(
        'missal_hidden_prayers',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<List<String>?>(
        $UserSettingsTableTable.$convertermissalHiddenPrayers,
      );
  static const VerificationMeta _angelusReminderEnabledMeta =
      const VerificationMeta('angelusReminderEnabled');
  @override
  late final GeneratedColumn<bool> angelusReminderEnabled =
      GeneratedColumn<bool>(
        'angelus_reminder_enabled',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("angelus_reminder_enabled" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  static const VerificationMeta _angelusMorningEnabledMeta =
      const VerificationMeta('angelusMorningEnabled');
  @override
  late final GeneratedColumn<bool> angelusMorningEnabled =
      GeneratedColumn<bool>(
        'angelus_morning_enabled',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("angelus_morning_enabled" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  static const VerificationMeta _angelusMiddayEnabledMeta =
      const VerificationMeta('angelusMiddayEnabled');
  @override
  late final GeneratedColumn<bool> angelusMiddayEnabled = GeneratedColumn<bool>(
    'angelus_midday_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("angelus_midday_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _angelusEveningEnabledMeta =
      const VerificationMeta('angelusEveningEnabled');
  @override
  late final GeneratedColumn<bool> angelusEveningEnabled =
      GeneratedColumn<bool>(
        'angelus_evening_enabled',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("angelus_evening_enabled" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  static const VerificationMeta _rosaryReminderEnabledMeta =
      const VerificationMeta('rosaryReminderEnabled');
  @override
  late final GeneratedColumn<bool> rosaryReminderEnabled =
      GeneratedColumn<bool>(
        'rosary_reminder_enabled',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("rosary_reminder_enabled" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  static const VerificationMeta _rosaryReminderHourMeta =
      const VerificationMeta('rosaryReminderHour');
  @override
  late final GeneratedColumn<int> rosaryReminderHour = GeneratedColumn<int>(
    'rosary_reminder_hour',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(20),
  );
  static const VerificationMeta _rosaryReminderMinuteMeta =
      const VerificationMeta('rosaryReminderMinute');
  @override
  late final GeneratedColumn<int> rosaryReminderMinute = GeneratedColumn<int>(
    'rosary_reminder_minute',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _morningPrayerReminderEnabledMeta =
      const VerificationMeta('morningPrayerReminderEnabled');
  @override
  late final GeneratedColumn<bool> morningPrayerReminderEnabled =
      GeneratedColumn<bool>(
        'morning_prayer_reminder_enabled',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("morning_prayer_reminder_enabled" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  static const VerificationMeta _morningPrayerReminderHourMeta =
      const VerificationMeta('morningPrayerReminderHour');
  @override
  late final GeneratedColumn<int> morningPrayerReminderHour =
      GeneratedColumn<int>(
        'morning_prayer_reminder_hour',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        defaultValue: const Constant(7),
      );
  static const VerificationMeta _morningPrayerReminderMinuteMeta =
      const VerificationMeta('morningPrayerReminderMinute');
  @override
  late final GeneratedColumn<int> morningPrayerReminderMinute =
      GeneratedColumn<int>(
        'morning_prayer_reminder_minute',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        defaultValue: const Constant(0),
      );
  static const VerificationMeta _nightPrayerReminderEnabledMeta =
      const VerificationMeta('nightPrayerReminderEnabled');
  @override
  late final GeneratedColumn<bool> nightPrayerReminderEnabled =
      GeneratedColumn<bool>(
        'night_prayer_reminder_enabled',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("night_prayer_reminder_enabled" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  static const VerificationMeta _nightPrayerReminderHourMeta =
      const VerificationMeta('nightPrayerReminderHour');
  @override
  late final GeneratedColumn<int> nightPrayerReminderHour =
      GeneratedColumn<int>(
        'night_prayer_reminder_hour',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        defaultValue: const Constant(21),
      );
  static const VerificationMeta _nightPrayerReminderMinuteMeta =
      const VerificationMeta('nightPrayerReminderMinute');
  @override
  late final GeneratedColumn<int> nightPrayerReminderMinute =
      GeneratedColumn<int>(
        'night_prayer_reminder_minute',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        defaultValue: const Constant(30),
      );
  static const VerificationMeta _novenaReminderEnabledMeta =
      const VerificationMeta('novenaReminderEnabled');
  @override
  late final GeneratedColumn<bool> novenaReminderEnabled =
      GeneratedColumn<bool>(
        'novena_reminder_enabled',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("novena_reminder_enabled" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  static const VerificationMeta _novenaReminderHourMeta =
      const VerificationMeta('novenaReminderHour');
  @override
  late final GeneratedColumn<int> novenaReminderHour = GeneratedColumn<int>(
    'novena_reminder_hour',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(20),
  );
  static const VerificationMeta _novenaReminderMinuteMeta =
      const VerificationMeta('novenaReminderMinute');
  @override
  late final GeneratedColumn<int> novenaReminderMinute = GeneratedColumn<int>(
    'novena_reminder_minute',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  late final GeneratedColumnWithTypeConverter<
    List<BibleRibbonBookmark>?,
    String
  >
  bibleRibbons =
      GeneratedColumn<String>(
        'bible_ribbons',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<List<BibleRibbonBookmark>?>(
        $UserSettingsTableTable.$converterbibleRibbons,
      );
  static const VerificationMeta _fontSizeMeta = const VerificationMeta(
    'fontSize',
  );
  @override
  late final GeneratedColumn<double> fontSize = GeneratedColumn<double>(
    'font_size',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(16.0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    primaryLanguageCode,
    compareLanguageCode,
    primaryBibleTranslation,
    compareBibleTranslation,
    preferredVersions,
    hapticsEnabled,
    appThemeModeCode,
    sundayNotificationsEnabled,
    showBibleTranslationSelectors,
    bibleNumberingSystemCode,
    prayerCatalogVersion,
    lastBibleBookNumber,
    lastBibleChapter,
    missalReadingsOnly,
    missalHiddenPrayers,
    angelusReminderEnabled,
    angelusMorningEnabled,
    angelusMiddayEnabled,
    angelusEveningEnabled,
    rosaryReminderEnabled,
    rosaryReminderHour,
    rosaryReminderMinute,
    morningPrayerReminderEnabled,
    morningPrayerReminderHour,
    morningPrayerReminderMinute,
    nightPrayerReminderEnabled,
    nightPrayerReminderHour,
    nightPrayerReminderMinute,
    novenaReminderEnabled,
    novenaReminderHour,
    novenaReminderMinute,
    bibleRibbons,
    fontSize,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserSettings> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('primary_language_code')) {
      context.handle(
        _primaryLanguageCodeMeta,
        primaryLanguageCode.isAcceptableOrUnknown(
          data['primary_language_code']!,
          _primaryLanguageCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_primaryLanguageCodeMeta);
    }
    if (data.containsKey('compare_language_code')) {
      context.handle(
        _compareLanguageCodeMeta,
        compareLanguageCode.isAcceptableOrUnknown(
          data['compare_language_code']!,
          _compareLanguageCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_compareLanguageCodeMeta);
    }
    if (data.containsKey('primary_bible_translation')) {
      context.handle(
        _primaryBibleTranslationMeta,
        primaryBibleTranslation.isAcceptableOrUnknown(
          data['primary_bible_translation']!,
          _primaryBibleTranslationMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_primaryBibleTranslationMeta);
    }
    if (data.containsKey('compare_bible_translation')) {
      context.handle(
        _compareBibleTranslationMeta,
        compareBibleTranslation.isAcceptableOrUnknown(
          data['compare_bible_translation']!,
          _compareBibleTranslationMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_compareBibleTranslationMeta);
    }
    if (data.containsKey('haptics_enabled')) {
      context.handle(
        _hapticsEnabledMeta,
        hapticsEnabled.isAcceptableOrUnknown(
          data['haptics_enabled']!,
          _hapticsEnabledMeta,
        ),
      );
    }
    if (data.containsKey('app_theme_mode_code')) {
      context.handle(
        _appThemeModeCodeMeta,
        appThemeModeCode.isAcceptableOrUnknown(
          data['app_theme_mode_code']!,
          _appThemeModeCodeMeta,
        ),
      );
    }
    if (data.containsKey('sunday_notifications_enabled')) {
      context.handle(
        _sundayNotificationsEnabledMeta,
        sundayNotificationsEnabled.isAcceptableOrUnknown(
          data['sunday_notifications_enabled']!,
          _sundayNotificationsEnabledMeta,
        ),
      );
    }
    if (data.containsKey('show_bible_translation_selectors')) {
      context.handle(
        _showBibleTranslationSelectorsMeta,
        showBibleTranslationSelectors.isAcceptableOrUnknown(
          data['show_bible_translation_selectors']!,
          _showBibleTranslationSelectorsMeta,
        ),
      );
    }
    if (data.containsKey('bible_numbering_system_code')) {
      context.handle(
        _bibleNumberingSystemCodeMeta,
        bibleNumberingSystemCode.isAcceptableOrUnknown(
          data['bible_numbering_system_code']!,
          _bibleNumberingSystemCodeMeta,
        ),
      );
    }
    if (data.containsKey('prayer_catalog_version')) {
      context.handle(
        _prayerCatalogVersionMeta,
        prayerCatalogVersion.isAcceptableOrUnknown(
          data['prayer_catalog_version']!,
          _prayerCatalogVersionMeta,
        ),
      );
    }
    if (data.containsKey('last_bible_book_number')) {
      context.handle(
        _lastBibleBookNumberMeta,
        lastBibleBookNumber.isAcceptableOrUnknown(
          data['last_bible_book_number']!,
          _lastBibleBookNumberMeta,
        ),
      );
    }
    if (data.containsKey('last_bible_chapter')) {
      context.handle(
        _lastBibleChapterMeta,
        lastBibleChapter.isAcceptableOrUnknown(
          data['last_bible_chapter']!,
          _lastBibleChapterMeta,
        ),
      );
    }
    if (data.containsKey('missal_readings_only')) {
      context.handle(
        _missalReadingsOnlyMeta,
        missalReadingsOnly.isAcceptableOrUnknown(
          data['missal_readings_only']!,
          _missalReadingsOnlyMeta,
        ),
      );
    }
    if (data.containsKey('angelus_reminder_enabled')) {
      context.handle(
        _angelusReminderEnabledMeta,
        angelusReminderEnabled.isAcceptableOrUnknown(
          data['angelus_reminder_enabled']!,
          _angelusReminderEnabledMeta,
        ),
      );
    }
    if (data.containsKey('angelus_morning_enabled')) {
      context.handle(
        _angelusMorningEnabledMeta,
        angelusMorningEnabled.isAcceptableOrUnknown(
          data['angelus_morning_enabled']!,
          _angelusMorningEnabledMeta,
        ),
      );
    }
    if (data.containsKey('angelus_midday_enabled')) {
      context.handle(
        _angelusMiddayEnabledMeta,
        angelusMiddayEnabled.isAcceptableOrUnknown(
          data['angelus_midday_enabled']!,
          _angelusMiddayEnabledMeta,
        ),
      );
    }
    if (data.containsKey('angelus_evening_enabled')) {
      context.handle(
        _angelusEveningEnabledMeta,
        angelusEveningEnabled.isAcceptableOrUnknown(
          data['angelus_evening_enabled']!,
          _angelusEveningEnabledMeta,
        ),
      );
    }
    if (data.containsKey('rosary_reminder_enabled')) {
      context.handle(
        _rosaryReminderEnabledMeta,
        rosaryReminderEnabled.isAcceptableOrUnknown(
          data['rosary_reminder_enabled']!,
          _rosaryReminderEnabledMeta,
        ),
      );
    }
    if (data.containsKey('rosary_reminder_hour')) {
      context.handle(
        _rosaryReminderHourMeta,
        rosaryReminderHour.isAcceptableOrUnknown(
          data['rosary_reminder_hour']!,
          _rosaryReminderHourMeta,
        ),
      );
    }
    if (data.containsKey('rosary_reminder_minute')) {
      context.handle(
        _rosaryReminderMinuteMeta,
        rosaryReminderMinute.isAcceptableOrUnknown(
          data['rosary_reminder_minute']!,
          _rosaryReminderMinuteMeta,
        ),
      );
    }
    if (data.containsKey('morning_prayer_reminder_enabled')) {
      context.handle(
        _morningPrayerReminderEnabledMeta,
        morningPrayerReminderEnabled.isAcceptableOrUnknown(
          data['morning_prayer_reminder_enabled']!,
          _morningPrayerReminderEnabledMeta,
        ),
      );
    }
    if (data.containsKey('morning_prayer_reminder_hour')) {
      context.handle(
        _morningPrayerReminderHourMeta,
        morningPrayerReminderHour.isAcceptableOrUnknown(
          data['morning_prayer_reminder_hour']!,
          _morningPrayerReminderHourMeta,
        ),
      );
    }
    if (data.containsKey('morning_prayer_reminder_minute')) {
      context.handle(
        _morningPrayerReminderMinuteMeta,
        morningPrayerReminderMinute.isAcceptableOrUnknown(
          data['morning_prayer_reminder_minute']!,
          _morningPrayerReminderMinuteMeta,
        ),
      );
    }
    if (data.containsKey('night_prayer_reminder_enabled')) {
      context.handle(
        _nightPrayerReminderEnabledMeta,
        nightPrayerReminderEnabled.isAcceptableOrUnknown(
          data['night_prayer_reminder_enabled']!,
          _nightPrayerReminderEnabledMeta,
        ),
      );
    }
    if (data.containsKey('night_prayer_reminder_hour')) {
      context.handle(
        _nightPrayerReminderHourMeta,
        nightPrayerReminderHour.isAcceptableOrUnknown(
          data['night_prayer_reminder_hour']!,
          _nightPrayerReminderHourMeta,
        ),
      );
    }
    if (data.containsKey('night_prayer_reminder_minute')) {
      context.handle(
        _nightPrayerReminderMinuteMeta,
        nightPrayerReminderMinute.isAcceptableOrUnknown(
          data['night_prayer_reminder_minute']!,
          _nightPrayerReminderMinuteMeta,
        ),
      );
    }
    if (data.containsKey('novena_reminder_enabled')) {
      context.handle(
        _novenaReminderEnabledMeta,
        novenaReminderEnabled.isAcceptableOrUnknown(
          data['novena_reminder_enabled']!,
          _novenaReminderEnabledMeta,
        ),
      );
    }
    if (data.containsKey('novena_reminder_hour')) {
      context.handle(
        _novenaReminderHourMeta,
        novenaReminderHour.isAcceptableOrUnknown(
          data['novena_reminder_hour']!,
          _novenaReminderHourMeta,
        ),
      );
    }
    if (data.containsKey('novena_reminder_minute')) {
      context.handle(
        _novenaReminderMinuteMeta,
        novenaReminderMinute.isAcceptableOrUnknown(
          data['novena_reminder_minute']!,
          _novenaReminderMinuteMeta,
        ),
      );
    }
    if (data.containsKey('font_size')) {
      context.handle(
        _fontSizeMeta,
        fontSize.isAcceptableOrUnknown(data['font_size']!, _fontSizeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserSettings map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserSettings(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      primaryLanguageCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}primary_language_code'],
      )!,
      compareLanguageCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}compare_language_code'],
      )!,
      primaryBibleTranslation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}primary_bible_translation'],
      )!,
      compareBibleTranslation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}compare_bible_translation'],
      )!,
      preferredVersions: $UserSettingsTableTable.$converterpreferredVersions
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.string,
              data['${effectivePrefix}preferred_versions'],
            ),
          ),
      hapticsEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}haptics_enabled'],
      )!,
      appThemeModeCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app_theme_mode_code'],
      )!,
      sundayNotificationsEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sunday_notifications_enabled'],
      )!,
      showBibleTranslationSelectors: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}show_bible_translation_selectors'],
      )!,
      bibleNumberingSystemCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bible_numbering_system_code'],
      )!,
      prayerCatalogVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}prayer_catalog_version'],
      )!,
      lastBibleBookNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_bible_book_number'],
      )!,
      lastBibleChapter: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_bible_chapter'],
      )!,
      missalReadingsOnly: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}missal_readings_only'],
      )!,
      missalHiddenPrayers: $UserSettingsTableTable.$convertermissalHiddenPrayers
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.string,
              data['${effectivePrefix}missal_hidden_prayers'],
            ),
          ),
      angelusReminderEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}angelus_reminder_enabled'],
      )!,
      angelusMorningEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}angelus_morning_enabled'],
      )!,
      angelusMiddayEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}angelus_midday_enabled'],
      )!,
      angelusEveningEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}angelus_evening_enabled'],
      )!,
      rosaryReminderEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}rosary_reminder_enabled'],
      )!,
      rosaryReminderHour: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rosary_reminder_hour'],
      )!,
      rosaryReminderMinute: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rosary_reminder_minute'],
      )!,
      morningPrayerReminderEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}morning_prayer_reminder_enabled'],
      )!,
      morningPrayerReminderHour: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}morning_prayer_reminder_hour'],
      )!,
      morningPrayerReminderMinute: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}morning_prayer_reminder_minute'],
      )!,
      nightPrayerReminderEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}night_prayer_reminder_enabled'],
      )!,
      nightPrayerReminderHour: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}night_prayer_reminder_hour'],
      )!,
      nightPrayerReminderMinute: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}night_prayer_reminder_minute'],
      )!,
      novenaReminderEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}novena_reminder_enabled'],
      )!,
      novenaReminderHour: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}novena_reminder_hour'],
      )!,
      novenaReminderMinute: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}novena_reminder_minute'],
      )!,
      bibleRibbons: $UserSettingsTableTable.$converterbibleRibbons.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}bible_ribbons'],
        ),
      ),
      fontSize: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}font_size'],
      )!,
    );
  }

  @override
  $UserSettingsTableTable createAlias(String alias) {
    return $UserSettingsTableTable(attachedDatabase, alias);
  }

  static TypeConverter<List<PrayerVersionPreference>?, String?>
  $converterpreferredVersions = NullAwareTypeConverter.wrap(
    const PreferredVersionsConverter(),
  );
  static TypeConverter<List<String>?, String?> $convertermissalHiddenPrayers =
      NullAwareTypeConverter.wrap(const StringListConverter());
  static TypeConverter<List<BibleRibbonBookmark>?, String?>
  $converterbibleRibbons = NullAwareTypeConverter.wrap(
    const BibleRibbonsConverter(),
  );
}

class UserSettingsTableCompanion extends UpdateCompanion<UserSettings> {
  final Value<int> id;
  final Value<String> primaryLanguageCode;
  final Value<String> compareLanguageCode;
  final Value<String> primaryBibleTranslation;
  final Value<String> compareBibleTranslation;
  final Value<List<PrayerVersionPreference>?> preferredVersions;
  final Value<bool> hapticsEnabled;
  final Value<String> appThemeModeCode;
  final Value<bool> sundayNotificationsEnabled;
  final Value<bool> showBibleTranslationSelectors;
  final Value<String> bibleNumberingSystemCode;
  final Value<int> prayerCatalogVersion;
  final Value<int> lastBibleBookNumber;
  final Value<int> lastBibleChapter;
  final Value<bool> missalReadingsOnly;
  final Value<List<String>?> missalHiddenPrayers;
  final Value<bool> angelusReminderEnabled;
  final Value<bool> angelusMorningEnabled;
  final Value<bool> angelusMiddayEnabled;
  final Value<bool> angelusEveningEnabled;
  final Value<bool> rosaryReminderEnabled;
  final Value<int> rosaryReminderHour;
  final Value<int> rosaryReminderMinute;
  final Value<bool> morningPrayerReminderEnabled;
  final Value<int> morningPrayerReminderHour;
  final Value<int> morningPrayerReminderMinute;
  final Value<bool> nightPrayerReminderEnabled;
  final Value<int> nightPrayerReminderHour;
  final Value<int> nightPrayerReminderMinute;
  final Value<bool> novenaReminderEnabled;
  final Value<int> novenaReminderHour;
  final Value<int> novenaReminderMinute;
  final Value<List<BibleRibbonBookmark>?> bibleRibbons;
  final Value<double> fontSize;
  const UserSettingsTableCompanion({
    this.id = const Value.absent(),
    this.primaryLanguageCode = const Value.absent(),
    this.compareLanguageCode = const Value.absent(),
    this.primaryBibleTranslation = const Value.absent(),
    this.compareBibleTranslation = const Value.absent(),
    this.preferredVersions = const Value.absent(),
    this.hapticsEnabled = const Value.absent(),
    this.appThemeModeCode = const Value.absent(),
    this.sundayNotificationsEnabled = const Value.absent(),
    this.showBibleTranslationSelectors = const Value.absent(),
    this.bibleNumberingSystemCode = const Value.absent(),
    this.prayerCatalogVersion = const Value.absent(),
    this.lastBibleBookNumber = const Value.absent(),
    this.lastBibleChapter = const Value.absent(),
    this.missalReadingsOnly = const Value.absent(),
    this.missalHiddenPrayers = const Value.absent(),
    this.angelusReminderEnabled = const Value.absent(),
    this.angelusMorningEnabled = const Value.absent(),
    this.angelusMiddayEnabled = const Value.absent(),
    this.angelusEveningEnabled = const Value.absent(),
    this.rosaryReminderEnabled = const Value.absent(),
    this.rosaryReminderHour = const Value.absent(),
    this.rosaryReminderMinute = const Value.absent(),
    this.morningPrayerReminderEnabled = const Value.absent(),
    this.morningPrayerReminderHour = const Value.absent(),
    this.morningPrayerReminderMinute = const Value.absent(),
    this.nightPrayerReminderEnabled = const Value.absent(),
    this.nightPrayerReminderHour = const Value.absent(),
    this.nightPrayerReminderMinute = const Value.absent(),
    this.novenaReminderEnabled = const Value.absent(),
    this.novenaReminderHour = const Value.absent(),
    this.novenaReminderMinute = const Value.absent(),
    this.bibleRibbons = const Value.absent(),
    this.fontSize = const Value.absent(),
  });
  UserSettingsTableCompanion.insert({
    this.id = const Value.absent(),
    required String primaryLanguageCode,
    required String compareLanguageCode,
    required String primaryBibleTranslation,
    required String compareBibleTranslation,
    this.preferredVersions = const Value.absent(),
    this.hapticsEnabled = const Value.absent(),
    this.appThemeModeCode = const Value.absent(),
    this.sundayNotificationsEnabled = const Value.absent(),
    this.showBibleTranslationSelectors = const Value.absent(),
    this.bibleNumberingSystemCode = const Value.absent(),
    this.prayerCatalogVersion = const Value.absent(),
    this.lastBibleBookNumber = const Value.absent(),
    this.lastBibleChapter = const Value.absent(),
    this.missalReadingsOnly = const Value.absent(),
    this.missalHiddenPrayers = const Value.absent(),
    this.angelusReminderEnabled = const Value.absent(),
    this.angelusMorningEnabled = const Value.absent(),
    this.angelusMiddayEnabled = const Value.absent(),
    this.angelusEveningEnabled = const Value.absent(),
    this.rosaryReminderEnabled = const Value.absent(),
    this.rosaryReminderHour = const Value.absent(),
    this.rosaryReminderMinute = const Value.absent(),
    this.morningPrayerReminderEnabled = const Value.absent(),
    this.morningPrayerReminderHour = const Value.absent(),
    this.morningPrayerReminderMinute = const Value.absent(),
    this.nightPrayerReminderEnabled = const Value.absent(),
    this.nightPrayerReminderHour = const Value.absent(),
    this.nightPrayerReminderMinute = const Value.absent(),
    this.novenaReminderEnabled = const Value.absent(),
    this.novenaReminderHour = const Value.absent(),
    this.novenaReminderMinute = const Value.absent(),
    this.bibleRibbons = const Value.absent(),
    this.fontSize = const Value.absent(),
  }) : primaryLanguageCode = Value(primaryLanguageCode),
       compareLanguageCode = Value(compareLanguageCode),
       primaryBibleTranslation = Value(primaryBibleTranslation),
       compareBibleTranslation = Value(compareBibleTranslation);
  static Insertable<UserSettings> custom({
    Expression<int>? id,
    Expression<String>? primaryLanguageCode,
    Expression<String>? compareLanguageCode,
    Expression<String>? primaryBibleTranslation,
    Expression<String>? compareBibleTranslation,
    Expression<String>? preferredVersions,
    Expression<bool>? hapticsEnabled,
    Expression<String>? appThemeModeCode,
    Expression<bool>? sundayNotificationsEnabled,
    Expression<bool>? showBibleTranslationSelectors,
    Expression<String>? bibleNumberingSystemCode,
    Expression<int>? prayerCatalogVersion,
    Expression<int>? lastBibleBookNumber,
    Expression<int>? lastBibleChapter,
    Expression<bool>? missalReadingsOnly,
    Expression<String>? missalHiddenPrayers,
    Expression<bool>? angelusReminderEnabled,
    Expression<bool>? angelusMorningEnabled,
    Expression<bool>? angelusMiddayEnabled,
    Expression<bool>? angelusEveningEnabled,
    Expression<bool>? rosaryReminderEnabled,
    Expression<int>? rosaryReminderHour,
    Expression<int>? rosaryReminderMinute,
    Expression<bool>? morningPrayerReminderEnabled,
    Expression<int>? morningPrayerReminderHour,
    Expression<int>? morningPrayerReminderMinute,
    Expression<bool>? nightPrayerReminderEnabled,
    Expression<int>? nightPrayerReminderHour,
    Expression<int>? nightPrayerReminderMinute,
    Expression<bool>? novenaReminderEnabled,
    Expression<int>? novenaReminderHour,
    Expression<int>? novenaReminderMinute,
    Expression<String>? bibleRibbons,
    Expression<double>? fontSize,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (primaryLanguageCode != null)
        'primary_language_code': primaryLanguageCode,
      if (compareLanguageCode != null)
        'compare_language_code': compareLanguageCode,
      if (primaryBibleTranslation != null)
        'primary_bible_translation': primaryBibleTranslation,
      if (compareBibleTranslation != null)
        'compare_bible_translation': compareBibleTranslation,
      if (preferredVersions != null) 'preferred_versions': preferredVersions,
      if (hapticsEnabled != null) 'haptics_enabled': hapticsEnabled,
      if (appThemeModeCode != null) 'app_theme_mode_code': appThemeModeCode,
      if (sundayNotificationsEnabled != null)
        'sunday_notifications_enabled': sundayNotificationsEnabled,
      if (showBibleTranslationSelectors != null)
        'show_bible_translation_selectors': showBibleTranslationSelectors,
      if (bibleNumberingSystemCode != null)
        'bible_numbering_system_code': bibleNumberingSystemCode,
      if (prayerCatalogVersion != null)
        'prayer_catalog_version': prayerCatalogVersion,
      if (lastBibleBookNumber != null)
        'last_bible_book_number': lastBibleBookNumber,
      if (lastBibleChapter != null) 'last_bible_chapter': lastBibleChapter,
      if (missalReadingsOnly != null)
        'missal_readings_only': missalReadingsOnly,
      if (missalHiddenPrayers != null)
        'missal_hidden_prayers': missalHiddenPrayers,
      if (angelusReminderEnabled != null)
        'angelus_reminder_enabled': angelusReminderEnabled,
      if (angelusMorningEnabled != null)
        'angelus_morning_enabled': angelusMorningEnabled,
      if (angelusMiddayEnabled != null)
        'angelus_midday_enabled': angelusMiddayEnabled,
      if (angelusEveningEnabled != null)
        'angelus_evening_enabled': angelusEveningEnabled,
      if (rosaryReminderEnabled != null)
        'rosary_reminder_enabled': rosaryReminderEnabled,
      if (rosaryReminderHour != null)
        'rosary_reminder_hour': rosaryReminderHour,
      if (rosaryReminderMinute != null)
        'rosary_reminder_minute': rosaryReminderMinute,
      if (morningPrayerReminderEnabled != null)
        'morning_prayer_reminder_enabled': morningPrayerReminderEnabled,
      if (morningPrayerReminderHour != null)
        'morning_prayer_reminder_hour': morningPrayerReminderHour,
      if (morningPrayerReminderMinute != null)
        'morning_prayer_reminder_minute': morningPrayerReminderMinute,
      if (nightPrayerReminderEnabled != null)
        'night_prayer_reminder_enabled': nightPrayerReminderEnabled,
      if (nightPrayerReminderHour != null)
        'night_prayer_reminder_hour': nightPrayerReminderHour,
      if (nightPrayerReminderMinute != null)
        'night_prayer_reminder_minute': nightPrayerReminderMinute,
      if (novenaReminderEnabled != null)
        'novena_reminder_enabled': novenaReminderEnabled,
      if (novenaReminderHour != null)
        'novena_reminder_hour': novenaReminderHour,
      if (novenaReminderMinute != null)
        'novena_reminder_minute': novenaReminderMinute,
      if (bibleRibbons != null) 'bible_ribbons': bibleRibbons,
      if (fontSize != null) 'font_size': fontSize,
    });
  }

  UserSettingsTableCompanion copyWith({
    Value<int>? id,
    Value<String>? primaryLanguageCode,
    Value<String>? compareLanguageCode,
    Value<String>? primaryBibleTranslation,
    Value<String>? compareBibleTranslation,
    Value<List<PrayerVersionPreference>?>? preferredVersions,
    Value<bool>? hapticsEnabled,
    Value<String>? appThemeModeCode,
    Value<bool>? sundayNotificationsEnabled,
    Value<bool>? showBibleTranslationSelectors,
    Value<String>? bibleNumberingSystemCode,
    Value<int>? prayerCatalogVersion,
    Value<int>? lastBibleBookNumber,
    Value<int>? lastBibleChapter,
    Value<bool>? missalReadingsOnly,
    Value<List<String>?>? missalHiddenPrayers,
    Value<bool>? angelusReminderEnabled,
    Value<bool>? angelusMorningEnabled,
    Value<bool>? angelusMiddayEnabled,
    Value<bool>? angelusEveningEnabled,
    Value<bool>? rosaryReminderEnabled,
    Value<int>? rosaryReminderHour,
    Value<int>? rosaryReminderMinute,
    Value<bool>? morningPrayerReminderEnabled,
    Value<int>? morningPrayerReminderHour,
    Value<int>? morningPrayerReminderMinute,
    Value<bool>? nightPrayerReminderEnabled,
    Value<int>? nightPrayerReminderHour,
    Value<int>? nightPrayerReminderMinute,
    Value<bool>? novenaReminderEnabled,
    Value<int>? novenaReminderHour,
    Value<int>? novenaReminderMinute,
    Value<List<BibleRibbonBookmark>?>? bibleRibbons,
    Value<double>? fontSize,
  }) {
    return UserSettingsTableCompanion(
      id: id ?? this.id,
      primaryLanguageCode: primaryLanguageCode ?? this.primaryLanguageCode,
      compareLanguageCode: compareLanguageCode ?? this.compareLanguageCode,
      primaryBibleTranslation:
          primaryBibleTranslation ?? this.primaryBibleTranslation,
      compareBibleTranslation:
          compareBibleTranslation ?? this.compareBibleTranslation,
      preferredVersions: preferredVersions ?? this.preferredVersions,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      appThemeModeCode: appThemeModeCode ?? this.appThemeModeCode,
      sundayNotificationsEnabled:
          sundayNotificationsEnabled ?? this.sundayNotificationsEnabled,
      showBibleTranslationSelectors:
          showBibleTranslationSelectors ?? this.showBibleTranslationSelectors,
      bibleNumberingSystemCode:
          bibleNumberingSystemCode ?? this.bibleNumberingSystemCode,
      prayerCatalogVersion: prayerCatalogVersion ?? this.prayerCatalogVersion,
      lastBibleBookNumber: lastBibleBookNumber ?? this.lastBibleBookNumber,
      lastBibleChapter: lastBibleChapter ?? this.lastBibleChapter,
      missalReadingsOnly: missalReadingsOnly ?? this.missalReadingsOnly,
      missalHiddenPrayers: missalHiddenPrayers ?? this.missalHiddenPrayers,
      angelusReminderEnabled:
          angelusReminderEnabled ?? this.angelusReminderEnabled,
      angelusMorningEnabled:
          angelusMorningEnabled ?? this.angelusMorningEnabled,
      angelusMiddayEnabled: angelusMiddayEnabled ?? this.angelusMiddayEnabled,
      angelusEveningEnabled:
          angelusEveningEnabled ?? this.angelusEveningEnabled,
      rosaryReminderEnabled:
          rosaryReminderEnabled ?? this.rosaryReminderEnabled,
      rosaryReminderHour: rosaryReminderHour ?? this.rosaryReminderHour,
      rosaryReminderMinute: rosaryReminderMinute ?? this.rosaryReminderMinute,
      morningPrayerReminderEnabled:
          morningPrayerReminderEnabled ?? this.morningPrayerReminderEnabled,
      morningPrayerReminderHour:
          morningPrayerReminderHour ?? this.morningPrayerReminderHour,
      morningPrayerReminderMinute:
          morningPrayerReminderMinute ?? this.morningPrayerReminderMinute,
      nightPrayerReminderEnabled:
          nightPrayerReminderEnabled ?? this.nightPrayerReminderEnabled,
      nightPrayerReminderHour:
          nightPrayerReminderHour ?? this.nightPrayerReminderHour,
      nightPrayerReminderMinute:
          nightPrayerReminderMinute ?? this.nightPrayerReminderMinute,
      novenaReminderEnabled:
          novenaReminderEnabled ?? this.novenaReminderEnabled,
      novenaReminderHour: novenaReminderHour ?? this.novenaReminderHour,
      novenaReminderMinute: novenaReminderMinute ?? this.novenaReminderMinute,
      bibleRibbons: bibleRibbons ?? this.bibleRibbons,
      fontSize: fontSize ?? this.fontSize,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (primaryLanguageCode.present) {
      map['primary_language_code'] = Variable<String>(
        primaryLanguageCode.value,
      );
    }
    if (compareLanguageCode.present) {
      map['compare_language_code'] = Variable<String>(
        compareLanguageCode.value,
      );
    }
    if (primaryBibleTranslation.present) {
      map['primary_bible_translation'] = Variable<String>(
        primaryBibleTranslation.value,
      );
    }
    if (compareBibleTranslation.present) {
      map['compare_bible_translation'] = Variable<String>(
        compareBibleTranslation.value,
      );
    }
    if (preferredVersions.present) {
      map['preferred_versions'] = Variable<String>(
        $UserSettingsTableTable.$converterpreferredVersions.toSql(
          preferredVersions.value,
        ),
      );
    }
    if (hapticsEnabled.present) {
      map['haptics_enabled'] = Variable<bool>(hapticsEnabled.value);
    }
    if (appThemeModeCode.present) {
      map['app_theme_mode_code'] = Variable<String>(appThemeModeCode.value);
    }
    if (sundayNotificationsEnabled.present) {
      map['sunday_notifications_enabled'] = Variable<bool>(
        sundayNotificationsEnabled.value,
      );
    }
    if (showBibleTranslationSelectors.present) {
      map['show_bible_translation_selectors'] = Variable<bool>(
        showBibleTranslationSelectors.value,
      );
    }
    if (bibleNumberingSystemCode.present) {
      map['bible_numbering_system_code'] = Variable<String>(
        bibleNumberingSystemCode.value,
      );
    }
    if (prayerCatalogVersion.present) {
      map['prayer_catalog_version'] = Variable<int>(prayerCatalogVersion.value);
    }
    if (lastBibleBookNumber.present) {
      map['last_bible_book_number'] = Variable<int>(lastBibleBookNumber.value);
    }
    if (lastBibleChapter.present) {
      map['last_bible_chapter'] = Variable<int>(lastBibleChapter.value);
    }
    if (missalReadingsOnly.present) {
      map['missal_readings_only'] = Variable<bool>(missalReadingsOnly.value);
    }
    if (missalHiddenPrayers.present) {
      map['missal_hidden_prayers'] = Variable<String>(
        $UserSettingsTableTable.$convertermissalHiddenPrayers.toSql(
          missalHiddenPrayers.value,
        ),
      );
    }
    if (angelusReminderEnabled.present) {
      map['angelus_reminder_enabled'] = Variable<bool>(
        angelusReminderEnabled.value,
      );
    }
    if (angelusMorningEnabled.present) {
      map['angelus_morning_enabled'] = Variable<bool>(
        angelusMorningEnabled.value,
      );
    }
    if (angelusMiddayEnabled.present) {
      map['angelus_midday_enabled'] = Variable<bool>(
        angelusMiddayEnabled.value,
      );
    }
    if (angelusEveningEnabled.present) {
      map['angelus_evening_enabled'] = Variable<bool>(
        angelusEveningEnabled.value,
      );
    }
    if (rosaryReminderEnabled.present) {
      map['rosary_reminder_enabled'] = Variable<bool>(
        rosaryReminderEnabled.value,
      );
    }
    if (rosaryReminderHour.present) {
      map['rosary_reminder_hour'] = Variable<int>(rosaryReminderHour.value);
    }
    if (rosaryReminderMinute.present) {
      map['rosary_reminder_minute'] = Variable<int>(rosaryReminderMinute.value);
    }
    if (morningPrayerReminderEnabled.present) {
      map['morning_prayer_reminder_enabled'] = Variable<bool>(
        morningPrayerReminderEnabled.value,
      );
    }
    if (morningPrayerReminderHour.present) {
      map['morning_prayer_reminder_hour'] = Variable<int>(
        morningPrayerReminderHour.value,
      );
    }
    if (morningPrayerReminderMinute.present) {
      map['morning_prayer_reminder_minute'] = Variable<int>(
        morningPrayerReminderMinute.value,
      );
    }
    if (nightPrayerReminderEnabled.present) {
      map['night_prayer_reminder_enabled'] = Variable<bool>(
        nightPrayerReminderEnabled.value,
      );
    }
    if (nightPrayerReminderHour.present) {
      map['night_prayer_reminder_hour'] = Variable<int>(
        nightPrayerReminderHour.value,
      );
    }
    if (nightPrayerReminderMinute.present) {
      map['night_prayer_reminder_minute'] = Variable<int>(
        nightPrayerReminderMinute.value,
      );
    }
    if (novenaReminderEnabled.present) {
      map['novena_reminder_enabled'] = Variable<bool>(
        novenaReminderEnabled.value,
      );
    }
    if (novenaReminderHour.present) {
      map['novena_reminder_hour'] = Variable<int>(novenaReminderHour.value);
    }
    if (novenaReminderMinute.present) {
      map['novena_reminder_minute'] = Variable<int>(novenaReminderMinute.value);
    }
    if (bibleRibbons.present) {
      map['bible_ribbons'] = Variable<String>(
        $UserSettingsTableTable.$converterbibleRibbons.toSql(
          bibleRibbons.value,
        ),
      );
    }
    if (fontSize.present) {
      map['font_size'] = Variable<double>(fontSize.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserSettingsTableCompanion(')
          ..write('id: $id, ')
          ..write('primaryLanguageCode: $primaryLanguageCode, ')
          ..write('compareLanguageCode: $compareLanguageCode, ')
          ..write('primaryBibleTranslation: $primaryBibleTranslation, ')
          ..write('compareBibleTranslation: $compareBibleTranslation, ')
          ..write('preferredVersions: $preferredVersions, ')
          ..write('hapticsEnabled: $hapticsEnabled, ')
          ..write('appThemeModeCode: $appThemeModeCode, ')
          ..write('sundayNotificationsEnabled: $sundayNotificationsEnabled, ')
          ..write(
            'showBibleTranslationSelectors: $showBibleTranslationSelectors, ',
          )
          ..write('bibleNumberingSystemCode: $bibleNumberingSystemCode, ')
          ..write('prayerCatalogVersion: $prayerCatalogVersion, ')
          ..write('lastBibleBookNumber: $lastBibleBookNumber, ')
          ..write('lastBibleChapter: $lastBibleChapter, ')
          ..write('missalReadingsOnly: $missalReadingsOnly, ')
          ..write('missalHiddenPrayers: $missalHiddenPrayers, ')
          ..write('angelusReminderEnabled: $angelusReminderEnabled, ')
          ..write('angelusMorningEnabled: $angelusMorningEnabled, ')
          ..write('angelusMiddayEnabled: $angelusMiddayEnabled, ')
          ..write('angelusEveningEnabled: $angelusEveningEnabled, ')
          ..write('rosaryReminderEnabled: $rosaryReminderEnabled, ')
          ..write('rosaryReminderHour: $rosaryReminderHour, ')
          ..write('rosaryReminderMinute: $rosaryReminderMinute, ')
          ..write(
            'morningPrayerReminderEnabled: $morningPrayerReminderEnabled, ',
          )
          ..write('morningPrayerReminderHour: $morningPrayerReminderHour, ')
          ..write('morningPrayerReminderMinute: $morningPrayerReminderMinute, ')
          ..write('nightPrayerReminderEnabled: $nightPrayerReminderEnabled, ')
          ..write('nightPrayerReminderHour: $nightPrayerReminderHour, ')
          ..write('nightPrayerReminderMinute: $nightPrayerReminderMinute, ')
          ..write('novenaReminderEnabled: $novenaReminderEnabled, ')
          ..write('novenaReminderHour: $novenaReminderHour, ')
          ..write('novenaReminderMinute: $novenaReminderMinute, ')
          ..write('bibleRibbons: $bibleRibbons, ')
          ..write('fontSize: $fontSize')
          ..write(')'))
        .toString();
  }
}

abstract class _$BibleDatabase extends GeneratedDatabase {
  _$BibleDatabase(QueryExecutor e) : super(e);
  $BibleDatabaseManager get managers => $BibleDatabaseManager(this);
  late final BibleVerses bibleVerses = BibleVerses(this);
  late final LectionaryReadings lectionaryReadings = LectionaryReadings(this);
  late final FavoritePassages favoritePassages = FavoritePassages(this);
  late final UserComments userComments = UserComments(this);
  late final LibraryBookmarks libraryBookmarks = LibraryBookmarks(this);
  late final BookReadingPositions bookReadingPositions = BookReadingPositions(
    this,
  );
  late final LibraryRibbons libraryRibbons = LibraryRibbons(this);
  late final LibraryDeskBooks libraryDeskBooks = LibraryDeskBooks(this);
  late final NovenaTrackers novenaTrackers = NovenaTrackers(this);
  late final ConscienceDrafts conscienceDrafts = ConscienceDrafts(this);
  late final Index idxBibleVersesLookup = Index(
    'idx_bible_verses_lookup',
    'CREATE INDEX idx_bible_verses_lookup ON bible_verses (translation_code, book_number, chapter)',
  );
  late final Index idxLectionaryKey = Index(
    'idx_lectionary_key',
    'CREATE INDEX idx_lectionary_key ON lectionary_readings (reading_key)',
  );
  late final Index idxUserCommentsDocNode = Index(
    'idx_user_comments_doc_node',
    'CREATE INDEX idx_user_comments_doc_node ON user_comments (document_id, node_id)',
  );
  late final Index idxFavoritePassagesBookCh = Index(
    'idx_favorite_passages_book_ch',
    'CREATE INDEX idx_favorite_passages_book_ch ON favorite_passages (book_number, chapter)',
  );
  late final $PrayersTable prayers = $PrayersTable(this);
  late final $UserSettingsTableTable userSettingsTable =
      $UserSettingsTableTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    bibleVerses,
    lectionaryReadings,
    favoritePassages,
    userComments,
    libraryBookmarks,
    bookReadingPositions,
    libraryRibbons,
    libraryDeskBooks,
    novenaTrackers,
    conscienceDrafts,
    idxBibleVersesLookup,
    idxLectionaryKey,
    idxUserCommentsDocNode,
    idxFavoritePassagesBookCh,
    prayers,
    userSettingsTable,
  ];
}

typedef $BibleVersesCreateCompanionBuilder =
    BibleVersesCompanion Function({
      Value<int> id,
      required int bookNumber,
      required String bookName,
      required int chapter,
      required int verseNumber,
      required String verseText,
      required String translationCode,
    });
typedef $BibleVersesUpdateCompanionBuilder =
    BibleVersesCompanion Function({
      Value<int> id,
      Value<int> bookNumber,
      Value<String> bookName,
      Value<int> chapter,
      Value<int> verseNumber,
      Value<String> verseText,
      Value<String> translationCode,
    });

class $BibleVersesFilterComposer
    extends Composer<_$BibleDatabase, BibleVerses> {
  $BibleVersesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bookNumber => $composableBuilder(
    column: $table.bookNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookName => $composableBuilder(
    column: $table.bookName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get chapter => $composableBuilder(
    column: $table.chapter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get verseNumber => $composableBuilder(
    column: $table.verseNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get verseText => $composableBuilder(
    column: $table.verseText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get translationCode => $composableBuilder(
    column: $table.translationCode,
    builder: (column) => ColumnFilters(column),
  );
}

class $BibleVersesOrderingComposer
    extends Composer<_$BibleDatabase, BibleVerses> {
  $BibleVersesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bookNumber => $composableBuilder(
    column: $table.bookNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookName => $composableBuilder(
    column: $table.bookName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get chapter => $composableBuilder(
    column: $table.chapter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get verseNumber => $composableBuilder(
    column: $table.verseNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verseText => $composableBuilder(
    column: $table.verseText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get translationCode => $composableBuilder(
    column: $table.translationCode,
    builder: (column) => ColumnOrderings(column),
  );
}

class $BibleVersesAnnotationComposer
    extends Composer<_$BibleDatabase, BibleVerses> {
  $BibleVersesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get bookNumber => $composableBuilder(
    column: $table.bookNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bookName =>
      $composableBuilder(column: $table.bookName, builder: (column) => column);

  GeneratedColumn<int> get chapter =>
      $composableBuilder(column: $table.chapter, builder: (column) => column);

  GeneratedColumn<int> get verseNumber => $composableBuilder(
    column: $table.verseNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get verseText =>
      $composableBuilder(column: $table.verseText, builder: (column) => column);

  GeneratedColumn<String> get translationCode => $composableBuilder(
    column: $table.translationCode,
    builder: (column) => column,
  );
}

class $BibleVersesTableManager
    extends
        RootTableManager<
          _$BibleDatabase,
          BibleVerses,
          BibleVerse,
          $BibleVersesFilterComposer,
          $BibleVersesOrderingComposer,
          $BibleVersesAnnotationComposer,
          $BibleVersesCreateCompanionBuilder,
          $BibleVersesUpdateCompanionBuilder,
          (
            BibleVerse,
            BaseReferences<_$BibleDatabase, BibleVerses, BibleVerse>,
          ),
          BibleVerse,
          PrefetchHooks Function()
        > {
  $BibleVersesTableManager(_$BibleDatabase db, BibleVerses table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $BibleVersesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $BibleVersesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $BibleVersesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> bookNumber = const Value.absent(),
                Value<String> bookName = const Value.absent(),
                Value<int> chapter = const Value.absent(),
                Value<int> verseNumber = const Value.absent(),
                Value<String> verseText = const Value.absent(),
                Value<String> translationCode = const Value.absent(),
              }) => BibleVersesCompanion(
                id: id,
                bookNumber: bookNumber,
                bookName: bookName,
                chapter: chapter,
                verseNumber: verseNumber,
                verseText: verseText,
                translationCode: translationCode,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int bookNumber,
                required String bookName,
                required int chapter,
                required int verseNumber,
                required String verseText,
                required String translationCode,
              }) => BibleVersesCompanion.insert(
                id: id,
                bookNumber: bookNumber,
                bookName: bookName,
                chapter: chapter,
                verseNumber: verseNumber,
                verseText: verseText,
                translationCode: translationCode,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<BibleVerses, BibleVerse>(table),
                  BaseReferences<_$BibleDatabase, BibleVerses, BibleVerse>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $BibleVersesProcessedTableManager =
    ProcessedTableManager<
      _$BibleDatabase,
      BibleVerses,
      BibleVerse,
      $BibleVersesFilterComposer,
      $BibleVersesOrderingComposer,
      $BibleVersesAnnotationComposer,
      $BibleVersesCreateCompanionBuilder,
      $BibleVersesUpdateCompanionBuilder,
      (BibleVerse, BaseReferences<_$BibleDatabase, BibleVerses, BibleVerse>),
      BibleVerse,
      PrefetchHooks Function()
    >;
typedef $LectionaryReadingsCreateCompanionBuilder =
    LectionaryReadingsCompanion Function({
      Value<int> id,
      required String readingKey,
      required String readingType,
      required int bookNumber,
      required String bookName,
      required int chapter,
      required String verseRange,
      required String citation,
    });
typedef $LectionaryReadingsUpdateCompanionBuilder =
    LectionaryReadingsCompanion Function({
      Value<int> id,
      Value<String> readingKey,
      Value<String> readingType,
      Value<int> bookNumber,
      Value<String> bookName,
      Value<int> chapter,
      Value<String> verseRange,
      Value<String> citation,
    });

class $LectionaryReadingsFilterComposer
    extends Composer<_$BibleDatabase, LectionaryReadings> {
  $LectionaryReadingsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get readingKey => $composableBuilder(
    column: $table.readingKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get readingType => $composableBuilder(
    column: $table.readingType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bookNumber => $composableBuilder(
    column: $table.bookNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookName => $composableBuilder(
    column: $table.bookName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get chapter => $composableBuilder(
    column: $table.chapter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get verseRange => $composableBuilder(
    column: $table.verseRange,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get citation => $composableBuilder(
    column: $table.citation,
    builder: (column) => ColumnFilters(column),
  );
}

class $LectionaryReadingsOrderingComposer
    extends Composer<_$BibleDatabase, LectionaryReadings> {
  $LectionaryReadingsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get readingKey => $composableBuilder(
    column: $table.readingKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get readingType => $composableBuilder(
    column: $table.readingType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bookNumber => $composableBuilder(
    column: $table.bookNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookName => $composableBuilder(
    column: $table.bookName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get chapter => $composableBuilder(
    column: $table.chapter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verseRange => $composableBuilder(
    column: $table.verseRange,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get citation => $composableBuilder(
    column: $table.citation,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LectionaryReadingsAnnotationComposer
    extends Composer<_$BibleDatabase, LectionaryReadings> {
  $LectionaryReadingsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get readingKey => $composableBuilder(
    column: $table.readingKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get readingType => $composableBuilder(
    column: $table.readingType,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bookNumber => $composableBuilder(
    column: $table.bookNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bookName =>
      $composableBuilder(column: $table.bookName, builder: (column) => column);

  GeneratedColumn<int> get chapter =>
      $composableBuilder(column: $table.chapter, builder: (column) => column);

  GeneratedColumn<String> get verseRange => $composableBuilder(
    column: $table.verseRange,
    builder: (column) => column,
  );

  GeneratedColumn<String> get citation =>
      $composableBuilder(column: $table.citation, builder: (column) => column);
}

class $LectionaryReadingsTableManager
    extends
        RootTableManager<
          _$BibleDatabase,
          LectionaryReadings,
          LectionaryReading,
          $LectionaryReadingsFilterComposer,
          $LectionaryReadingsOrderingComposer,
          $LectionaryReadingsAnnotationComposer,
          $LectionaryReadingsCreateCompanionBuilder,
          $LectionaryReadingsUpdateCompanionBuilder,
          (
            LectionaryReading,
            BaseReferences<
              _$BibleDatabase,
              LectionaryReadings,
              LectionaryReading
            >,
          ),
          LectionaryReading,
          PrefetchHooks Function()
        > {
  $LectionaryReadingsTableManager(_$BibleDatabase db, LectionaryReadings table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LectionaryReadingsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LectionaryReadingsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LectionaryReadingsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> readingKey = const Value.absent(),
                Value<String> readingType = const Value.absent(),
                Value<int> bookNumber = const Value.absent(),
                Value<String> bookName = const Value.absent(),
                Value<int> chapter = const Value.absent(),
                Value<String> verseRange = const Value.absent(),
                Value<String> citation = const Value.absent(),
              }) => LectionaryReadingsCompanion(
                id: id,
                readingKey: readingKey,
                readingType: readingType,
                bookNumber: bookNumber,
                bookName: bookName,
                chapter: chapter,
                verseRange: verseRange,
                citation: citation,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String readingKey,
                required String readingType,
                required int bookNumber,
                required String bookName,
                required int chapter,
                required String verseRange,
                required String citation,
              }) => LectionaryReadingsCompanion.insert(
                id: id,
                readingKey: readingKey,
                readingType: readingType,
                bookNumber: bookNumber,
                bookName: bookName,
                chapter: chapter,
                verseRange: verseRange,
                citation: citation,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LectionaryReadings, LectionaryReading>(table),
                  BaseReferences<
                    _$BibleDatabase,
                    LectionaryReadings,
                    LectionaryReading
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LectionaryReadingsProcessedTableManager =
    ProcessedTableManager<
      _$BibleDatabase,
      LectionaryReadings,
      LectionaryReading,
      $LectionaryReadingsFilterComposer,
      $LectionaryReadingsOrderingComposer,
      $LectionaryReadingsAnnotationComposer,
      $LectionaryReadingsCreateCompanionBuilder,
      $LectionaryReadingsUpdateCompanionBuilder,
      (
        LectionaryReading,
        BaseReferences<_$BibleDatabase, LectionaryReadings, LectionaryReading>,
      ),
      LectionaryReading,
      PrefetchHooks Function()
    >;
typedef $FavoritePassagesCreateCompanionBuilder =
    FavoritePassagesCompanion Function({
      Value<int> id,
      required int bookNumber,
      required String bookName,
      required int chapter,
      required int startVerse,
      required int endVerse,
      required String textPreview,
    });
typedef $FavoritePassagesUpdateCompanionBuilder =
    FavoritePassagesCompanion Function({
      Value<int> id,
      Value<int> bookNumber,
      Value<String> bookName,
      Value<int> chapter,
      Value<int> startVerse,
      Value<int> endVerse,
      Value<String> textPreview,
    });

class $FavoritePassagesFilterComposer
    extends Composer<_$BibleDatabase, FavoritePassages> {
  $FavoritePassagesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bookNumber => $composableBuilder(
    column: $table.bookNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookName => $composableBuilder(
    column: $table.bookName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get chapter => $composableBuilder(
    column: $table.chapter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startVerse => $composableBuilder(
    column: $table.startVerse,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endVerse => $composableBuilder(
    column: $table.endVerse,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get textPreview => $composableBuilder(
    column: $table.textPreview,
    builder: (column) => ColumnFilters(column),
  );
}

class $FavoritePassagesOrderingComposer
    extends Composer<_$BibleDatabase, FavoritePassages> {
  $FavoritePassagesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bookNumber => $composableBuilder(
    column: $table.bookNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookName => $composableBuilder(
    column: $table.bookName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get chapter => $composableBuilder(
    column: $table.chapter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startVerse => $composableBuilder(
    column: $table.startVerse,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endVerse => $composableBuilder(
    column: $table.endVerse,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get textPreview => $composableBuilder(
    column: $table.textPreview,
    builder: (column) => ColumnOrderings(column),
  );
}

class $FavoritePassagesAnnotationComposer
    extends Composer<_$BibleDatabase, FavoritePassages> {
  $FavoritePassagesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get bookNumber => $composableBuilder(
    column: $table.bookNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bookName =>
      $composableBuilder(column: $table.bookName, builder: (column) => column);

  GeneratedColumn<int> get chapter =>
      $composableBuilder(column: $table.chapter, builder: (column) => column);

  GeneratedColumn<int> get startVerse => $composableBuilder(
    column: $table.startVerse,
    builder: (column) => column,
  );

  GeneratedColumn<int> get endVerse =>
      $composableBuilder(column: $table.endVerse, builder: (column) => column);

  GeneratedColumn<String> get textPreview => $composableBuilder(
    column: $table.textPreview,
    builder: (column) => column,
  );
}

class $FavoritePassagesTableManager
    extends
        RootTableManager<
          _$BibleDatabase,
          FavoritePassages,
          FavoritePassage,
          $FavoritePassagesFilterComposer,
          $FavoritePassagesOrderingComposer,
          $FavoritePassagesAnnotationComposer,
          $FavoritePassagesCreateCompanionBuilder,
          $FavoritePassagesUpdateCompanionBuilder,
          (
            FavoritePassage,
            BaseReferences<_$BibleDatabase, FavoritePassages, FavoritePassage>,
          ),
          FavoritePassage,
          PrefetchHooks Function()
        > {
  $FavoritePassagesTableManager(_$BibleDatabase db, FavoritePassages table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $FavoritePassagesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $FavoritePassagesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $FavoritePassagesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> bookNumber = const Value.absent(),
                Value<String> bookName = const Value.absent(),
                Value<int> chapter = const Value.absent(),
                Value<int> startVerse = const Value.absent(),
                Value<int> endVerse = const Value.absent(),
                Value<String> textPreview = const Value.absent(),
              }) => FavoritePassagesCompanion(
                id: id,
                bookNumber: bookNumber,
                bookName: bookName,
                chapter: chapter,
                startVerse: startVerse,
                endVerse: endVerse,
                textPreview: textPreview,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int bookNumber,
                required String bookName,
                required int chapter,
                required int startVerse,
                required int endVerse,
                required String textPreview,
              }) => FavoritePassagesCompanion.insert(
                id: id,
                bookNumber: bookNumber,
                bookName: bookName,
                chapter: chapter,
                startVerse: startVerse,
                endVerse: endVerse,
                textPreview: textPreview,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<FavoritePassages, FavoritePassage>(table),
                  BaseReferences<
                    _$BibleDatabase,
                    FavoritePassages,
                    FavoritePassage
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $FavoritePassagesProcessedTableManager =
    ProcessedTableManager<
      _$BibleDatabase,
      FavoritePassages,
      FavoritePassage,
      $FavoritePassagesFilterComposer,
      $FavoritePassagesOrderingComposer,
      $FavoritePassagesAnnotationComposer,
      $FavoritePassagesCreateCompanionBuilder,
      $FavoritePassagesUpdateCompanionBuilder,
      (
        FavoritePassage,
        BaseReferences<_$BibleDatabase, FavoritePassages, FavoritePassage>,
      ),
      FavoritePassage,
      PrefetchHooks Function()
    >;
typedef $UserCommentsCreateCompanionBuilder =
    UserCommentsCompanion Function({
      Value<int> id,
      required String documentId,
      required int sectionIndex,
      required String nodeId,
      required String commentText,
      Value<String?> textPreview,
      required DateTime createdAt,
    });
typedef $UserCommentsUpdateCompanionBuilder =
    UserCommentsCompanion Function({
      Value<int> id,
      Value<String> documentId,
      Value<int> sectionIndex,
      Value<String> nodeId,
      Value<String> commentText,
      Value<String?> textPreview,
      Value<DateTime> createdAt,
    });

class $UserCommentsFilterComposer
    extends Composer<_$BibleDatabase, UserComments> {
  $UserCommentsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sectionIndex => $composableBuilder(
    column: $table.sectionIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get commentText => $composableBuilder(
    column: $table.commentText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get textPreview => $composableBuilder(
    column: $table.textPreview,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $UserCommentsOrderingComposer
    extends Composer<_$BibleDatabase, UserComments> {
  $UserCommentsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sectionIndex => $composableBuilder(
    column: $table.sectionIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get commentText => $composableBuilder(
    column: $table.commentText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get textPreview => $composableBuilder(
    column: $table.textPreview,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $UserCommentsAnnotationComposer
    extends Composer<_$BibleDatabase, UserComments> {
  $UserCommentsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sectionIndex => $composableBuilder(
    column: $table.sectionIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nodeId =>
      $composableBuilder(column: $table.nodeId, builder: (column) => column);

  GeneratedColumn<String> get commentText => $composableBuilder(
    column: $table.commentText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get textPreview => $composableBuilder(
    column: $table.textPreview,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $UserCommentsTableManager
    extends
        RootTableManager<
          _$BibleDatabase,
          UserComments,
          UserComment,
          $UserCommentsFilterComposer,
          $UserCommentsOrderingComposer,
          $UserCommentsAnnotationComposer,
          $UserCommentsCreateCompanionBuilder,
          $UserCommentsUpdateCompanionBuilder,
          (
            UserComment,
            BaseReferences<_$BibleDatabase, UserComments, UserComment>,
          ),
          UserComment,
          PrefetchHooks Function()
        > {
  $UserCommentsTableManager(_$BibleDatabase db, UserComments table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $UserCommentsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $UserCommentsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $UserCommentsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> documentId = const Value.absent(),
                Value<int> sectionIndex = const Value.absent(),
                Value<String> nodeId = const Value.absent(),
                Value<String> commentText = const Value.absent(),
                Value<String?> textPreview = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => UserCommentsCompanion(
                id: id,
                documentId: documentId,
                sectionIndex: sectionIndex,
                nodeId: nodeId,
                commentText: commentText,
                textPreview: textPreview,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String documentId,
                required int sectionIndex,
                required String nodeId,
                required String commentText,
                Value<String?> textPreview = const Value.absent(),
                required DateTime createdAt,
              }) => UserCommentsCompanion.insert(
                id: id,
                documentId: documentId,
                sectionIndex: sectionIndex,
                nodeId: nodeId,
                commentText: commentText,
                textPreview: textPreview,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<UserComments, UserComment>(table),
                  BaseReferences<_$BibleDatabase, UserComments, UserComment>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $UserCommentsProcessedTableManager =
    ProcessedTableManager<
      _$BibleDatabase,
      UserComments,
      UserComment,
      $UserCommentsFilterComposer,
      $UserCommentsOrderingComposer,
      $UserCommentsAnnotationComposer,
      $UserCommentsCreateCompanionBuilder,
      $UserCommentsUpdateCompanionBuilder,
      (UserComment, BaseReferences<_$BibleDatabase, UserComments, UserComment>),
      UserComment,
      PrefetchHooks Function()
    >;
typedef $LibraryBookmarksCreateCompanionBuilder =
    LibraryBookmarksCompanion Function({
      Value<int> id,
      required String documentId,
      required int sectionIndex,
      required String nodeId,
      required String textPreview,
      required DateTime createdAt,
    });
typedef $LibraryBookmarksUpdateCompanionBuilder =
    LibraryBookmarksCompanion Function({
      Value<int> id,
      Value<String> documentId,
      Value<int> sectionIndex,
      Value<String> nodeId,
      Value<String> textPreview,
      Value<DateTime> createdAt,
    });

class $LibraryBookmarksFilterComposer
    extends Composer<_$BibleDatabase, LibraryBookmarks> {
  $LibraryBookmarksFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sectionIndex => $composableBuilder(
    column: $table.sectionIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get textPreview => $composableBuilder(
    column: $table.textPreview,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $LibraryBookmarksOrderingComposer
    extends Composer<_$BibleDatabase, LibraryBookmarks> {
  $LibraryBookmarksOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sectionIndex => $composableBuilder(
    column: $table.sectionIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get textPreview => $composableBuilder(
    column: $table.textPreview,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LibraryBookmarksAnnotationComposer
    extends Composer<_$BibleDatabase, LibraryBookmarks> {
  $LibraryBookmarksAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sectionIndex => $composableBuilder(
    column: $table.sectionIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nodeId =>
      $composableBuilder(column: $table.nodeId, builder: (column) => column);

  GeneratedColumn<String> get textPreview => $composableBuilder(
    column: $table.textPreview,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $LibraryBookmarksTableManager
    extends
        RootTableManager<
          _$BibleDatabase,
          LibraryBookmarks,
          LibraryBookmark,
          $LibraryBookmarksFilterComposer,
          $LibraryBookmarksOrderingComposer,
          $LibraryBookmarksAnnotationComposer,
          $LibraryBookmarksCreateCompanionBuilder,
          $LibraryBookmarksUpdateCompanionBuilder,
          (
            LibraryBookmark,
            BaseReferences<_$BibleDatabase, LibraryBookmarks, LibraryBookmark>,
          ),
          LibraryBookmark,
          PrefetchHooks Function()
        > {
  $LibraryBookmarksTableManager(_$BibleDatabase db, LibraryBookmarks table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LibraryBookmarksFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LibraryBookmarksOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LibraryBookmarksAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> documentId = const Value.absent(),
                Value<int> sectionIndex = const Value.absent(),
                Value<String> nodeId = const Value.absent(),
                Value<String> textPreview = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => LibraryBookmarksCompanion(
                id: id,
                documentId: documentId,
                sectionIndex: sectionIndex,
                nodeId: nodeId,
                textPreview: textPreview,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String documentId,
                required int sectionIndex,
                required String nodeId,
                required String textPreview,
                required DateTime createdAt,
              }) => LibraryBookmarksCompanion.insert(
                id: id,
                documentId: documentId,
                sectionIndex: sectionIndex,
                nodeId: nodeId,
                textPreview: textPreview,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LibraryBookmarks, LibraryBookmark>(table),
                  BaseReferences<
                    _$BibleDatabase,
                    LibraryBookmarks,
                    LibraryBookmark
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LibraryBookmarksProcessedTableManager =
    ProcessedTableManager<
      _$BibleDatabase,
      LibraryBookmarks,
      LibraryBookmark,
      $LibraryBookmarksFilterComposer,
      $LibraryBookmarksOrderingComposer,
      $LibraryBookmarksAnnotationComposer,
      $LibraryBookmarksCreateCompanionBuilder,
      $LibraryBookmarksUpdateCompanionBuilder,
      (
        LibraryBookmark,
        BaseReferences<_$BibleDatabase, LibraryBookmarks, LibraryBookmark>,
      ),
      LibraryBookmark,
      PrefetchHooks Function()
    >;
typedef $BookReadingPositionsCreateCompanionBuilder =
    BookReadingPositionsCompanion Function({
      required String bookId,
      Value<String?> volumeKey,
      Value<int> sectionIndex,
      Value<String?> sectionId,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $BookReadingPositionsUpdateCompanionBuilder =
    BookReadingPositionsCompanion Function({
      Value<String> bookId,
      Value<String?> volumeKey,
      Value<int> sectionIndex,
      Value<String?> sectionId,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $BookReadingPositionsFilterComposer
    extends Composer<_$BibleDatabase, BookReadingPositions> {
  $BookReadingPositionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get volumeKey => $composableBuilder(
    column: $table.volumeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sectionIndex => $composableBuilder(
    column: $table.sectionIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sectionId => $composableBuilder(
    column: $table.sectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $BookReadingPositionsOrderingComposer
    extends Composer<_$BibleDatabase, BookReadingPositions> {
  $BookReadingPositionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get volumeKey => $composableBuilder(
    column: $table.volumeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sectionIndex => $composableBuilder(
    column: $table.sectionIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sectionId => $composableBuilder(
    column: $table.sectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $BookReadingPositionsAnnotationComposer
    extends Composer<_$BibleDatabase, BookReadingPositions> {
  $BookReadingPositionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get bookId =>
      $composableBuilder(column: $table.bookId, builder: (column) => column);

  GeneratedColumn<String> get volumeKey =>
      $composableBuilder(column: $table.volumeKey, builder: (column) => column);

  GeneratedColumn<int> get sectionIndex => $composableBuilder(
    column: $table.sectionIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sectionId =>
      $composableBuilder(column: $table.sectionId, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $BookReadingPositionsTableManager
    extends
        RootTableManager<
          _$BibleDatabase,
          BookReadingPositions,
          BookReadingPosition,
          $BookReadingPositionsFilterComposer,
          $BookReadingPositionsOrderingComposer,
          $BookReadingPositionsAnnotationComposer,
          $BookReadingPositionsCreateCompanionBuilder,
          $BookReadingPositionsUpdateCompanionBuilder,
          (
            BookReadingPosition,
            BaseReferences<
              _$BibleDatabase,
              BookReadingPositions,
              BookReadingPosition
            >,
          ),
          BookReadingPosition,
          PrefetchHooks Function()
        > {
  $BookReadingPositionsTableManager(
    _$BibleDatabase db,
    BookReadingPositions table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $BookReadingPositionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $BookReadingPositionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $BookReadingPositionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> bookId = const Value.absent(),
                Value<String?> volumeKey = const Value.absent(),
                Value<int> sectionIndex = const Value.absent(),
                Value<String?> sectionId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BookReadingPositionsCompanion(
                bookId: bookId,
                volumeKey: volumeKey,
                sectionIndex: sectionIndex,
                sectionId: sectionId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String bookId,
                Value<String?> volumeKey = const Value.absent(),
                Value<int> sectionIndex = const Value.absent(),
                Value<String?> sectionId = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => BookReadingPositionsCompanion.insert(
                bookId: bookId,
                volumeKey: volumeKey,
                sectionIndex: sectionIndex,
                sectionId: sectionId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<BookReadingPositions, BookReadingPosition>(table),
                  BaseReferences<
                    _$BibleDatabase,
                    BookReadingPositions,
                    BookReadingPosition
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $BookReadingPositionsProcessedTableManager =
    ProcessedTableManager<
      _$BibleDatabase,
      BookReadingPositions,
      BookReadingPosition,
      $BookReadingPositionsFilterComposer,
      $BookReadingPositionsOrderingComposer,
      $BookReadingPositionsAnnotationComposer,
      $BookReadingPositionsCreateCompanionBuilder,
      $BookReadingPositionsUpdateCompanionBuilder,
      (
        BookReadingPosition,
        BaseReferences<
          _$BibleDatabase,
          BookReadingPositions,
          BookReadingPosition
        >,
      ),
      BookReadingPosition,
      PrefetchHooks Function()
    >;
typedef $LibraryRibbonsCreateCompanionBuilder =
    LibraryRibbonsCompanion Function({
      required String bookId,
      required int ribbonIndex,
      Value<String?> volumeKey,
      required int sectionIndex,
      Value<String?> sectionId,
      Value<String?> sectionTitle,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $LibraryRibbonsUpdateCompanionBuilder =
    LibraryRibbonsCompanion Function({
      Value<String> bookId,
      Value<int> ribbonIndex,
      Value<String?> volumeKey,
      Value<int> sectionIndex,
      Value<String?> sectionId,
      Value<String?> sectionTitle,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $LibraryRibbonsFilterComposer
    extends Composer<_$BibleDatabase, LibraryRibbons> {
  $LibraryRibbonsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ribbonIndex => $composableBuilder(
    column: $table.ribbonIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get volumeKey => $composableBuilder(
    column: $table.volumeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sectionIndex => $composableBuilder(
    column: $table.sectionIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sectionId => $composableBuilder(
    column: $table.sectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sectionTitle => $composableBuilder(
    column: $table.sectionTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $LibraryRibbonsOrderingComposer
    extends Composer<_$BibleDatabase, LibraryRibbons> {
  $LibraryRibbonsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ribbonIndex => $composableBuilder(
    column: $table.ribbonIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get volumeKey => $composableBuilder(
    column: $table.volumeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sectionIndex => $composableBuilder(
    column: $table.sectionIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sectionId => $composableBuilder(
    column: $table.sectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sectionTitle => $composableBuilder(
    column: $table.sectionTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LibraryRibbonsAnnotationComposer
    extends Composer<_$BibleDatabase, LibraryRibbons> {
  $LibraryRibbonsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get bookId =>
      $composableBuilder(column: $table.bookId, builder: (column) => column);

  GeneratedColumn<int> get ribbonIndex => $composableBuilder(
    column: $table.ribbonIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get volumeKey =>
      $composableBuilder(column: $table.volumeKey, builder: (column) => column);

  GeneratedColumn<int> get sectionIndex => $composableBuilder(
    column: $table.sectionIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sectionId =>
      $composableBuilder(column: $table.sectionId, builder: (column) => column);

  GeneratedColumn<String> get sectionTitle => $composableBuilder(
    column: $table.sectionTitle,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $LibraryRibbonsTableManager
    extends
        RootTableManager<
          _$BibleDatabase,
          LibraryRibbons,
          LibraryRibbon,
          $LibraryRibbonsFilterComposer,
          $LibraryRibbonsOrderingComposer,
          $LibraryRibbonsAnnotationComposer,
          $LibraryRibbonsCreateCompanionBuilder,
          $LibraryRibbonsUpdateCompanionBuilder,
          (
            LibraryRibbon,
            BaseReferences<_$BibleDatabase, LibraryRibbons, LibraryRibbon>,
          ),
          LibraryRibbon,
          PrefetchHooks Function()
        > {
  $LibraryRibbonsTableManager(_$BibleDatabase db, LibraryRibbons table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LibraryRibbonsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LibraryRibbonsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LibraryRibbonsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> bookId = const Value.absent(),
                Value<int> ribbonIndex = const Value.absent(),
                Value<String?> volumeKey = const Value.absent(),
                Value<int> sectionIndex = const Value.absent(),
                Value<String?> sectionId = const Value.absent(),
                Value<String?> sectionTitle = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LibraryRibbonsCompanion(
                bookId: bookId,
                ribbonIndex: ribbonIndex,
                volumeKey: volumeKey,
                sectionIndex: sectionIndex,
                sectionId: sectionId,
                sectionTitle: sectionTitle,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String bookId,
                required int ribbonIndex,
                Value<String?> volumeKey = const Value.absent(),
                required int sectionIndex,
                Value<String?> sectionId = const Value.absent(),
                Value<String?> sectionTitle = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LibraryRibbonsCompanion.insert(
                bookId: bookId,
                ribbonIndex: ribbonIndex,
                volumeKey: volumeKey,
                sectionIndex: sectionIndex,
                sectionId: sectionId,
                sectionTitle: sectionTitle,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LibraryRibbons, LibraryRibbon>(table),
                  BaseReferences<
                    _$BibleDatabase,
                    LibraryRibbons,
                    LibraryRibbon
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LibraryRibbonsProcessedTableManager =
    ProcessedTableManager<
      _$BibleDatabase,
      LibraryRibbons,
      LibraryRibbon,
      $LibraryRibbonsFilterComposer,
      $LibraryRibbonsOrderingComposer,
      $LibraryRibbonsAnnotationComposer,
      $LibraryRibbonsCreateCompanionBuilder,
      $LibraryRibbonsUpdateCompanionBuilder,
      (
        LibraryRibbon,
        BaseReferences<_$BibleDatabase, LibraryRibbons, LibraryRibbon>,
      ),
      LibraryRibbon,
      PrefetchHooks Function()
    >;
typedef $LibraryDeskBooksCreateCompanionBuilder =
    LibraryDeskBooksCompanion Function({
      required String bookId,
      required DateTime addedAt,
      Value<int> rowid,
    });
typedef $LibraryDeskBooksUpdateCompanionBuilder =
    LibraryDeskBooksCompanion Function({
      Value<String> bookId,
      Value<DateTime> addedAt,
      Value<int> rowid,
    });

class $LibraryDeskBooksFilterComposer
    extends Composer<_$BibleDatabase, LibraryDeskBooks> {
  $LibraryDeskBooksFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $LibraryDeskBooksOrderingComposer
    extends Composer<_$BibleDatabase, LibraryDeskBooks> {
  $LibraryDeskBooksOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LibraryDeskBooksAnnotationComposer
    extends Composer<_$BibleDatabase, LibraryDeskBooks> {
  $LibraryDeskBooksAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get bookId =>
      $composableBuilder(column: $table.bookId, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);
}

class $LibraryDeskBooksTableManager
    extends
        RootTableManager<
          _$BibleDatabase,
          LibraryDeskBooks,
          LibraryDeskBook,
          $LibraryDeskBooksFilterComposer,
          $LibraryDeskBooksOrderingComposer,
          $LibraryDeskBooksAnnotationComposer,
          $LibraryDeskBooksCreateCompanionBuilder,
          $LibraryDeskBooksUpdateCompanionBuilder,
          (
            LibraryDeskBook,
            BaseReferences<_$BibleDatabase, LibraryDeskBooks, LibraryDeskBook>,
          ),
          LibraryDeskBook,
          PrefetchHooks Function()
        > {
  $LibraryDeskBooksTableManager(_$BibleDatabase db, LibraryDeskBooks table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LibraryDeskBooksFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LibraryDeskBooksOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LibraryDeskBooksAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> bookId = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LibraryDeskBooksCompanion(
                bookId: bookId,
                addedAt: addedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String bookId,
                required DateTime addedAt,
                Value<int> rowid = const Value.absent(),
              }) => LibraryDeskBooksCompanion.insert(
                bookId: bookId,
                addedAt: addedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LibraryDeskBooks, LibraryDeskBook>(table),
                  BaseReferences<
                    _$BibleDatabase,
                    LibraryDeskBooks,
                    LibraryDeskBook
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LibraryDeskBooksProcessedTableManager =
    ProcessedTableManager<
      _$BibleDatabase,
      LibraryDeskBooks,
      LibraryDeskBook,
      $LibraryDeskBooksFilterComposer,
      $LibraryDeskBooksOrderingComposer,
      $LibraryDeskBooksAnnotationComposer,
      $LibraryDeskBooksCreateCompanionBuilder,
      $LibraryDeskBooksUpdateCompanionBuilder,
      (
        LibraryDeskBook,
        BaseReferences<_$BibleDatabase, LibraryDeskBooks, LibraryDeskBook>,
      ),
      LibraryDeskBook,
      PrefetchHooks Function()
    >;
typedef $NovenaTrackersCreateCompanionBuilder =
    NovenaTrackersCompanion Function({
      required String novenaId,
      Value<String> intention,
      Value<String> completedDays,
      Value<int> currentDay,
      required DateTime startedAt,
      required DateTime updatedAt,
      Value<DateTime?> completedAt,
      Value<int> rowid,
    });
typedef $NovenaTrackersUpdateCompanionBuilder =
    NovenaTrackersCompanion Function({
      Value<String> novenaId,
      Value<String> intention,
      Value<String> completedDays,
      Value<int> currentDay,
      Value<DateTime> startedAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> completedAt,
      Value<int> rowid,
    });

class $NovenaTrackersFilterComposer
    extends Composer<_$BibleDatabase, NovenaTrackers> {
  $NovenaTrackersFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get novenaId => $composableBuilder(
    column: $table.novenaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get intention => $composableBuilder(
    column: $table.intention,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get completedDays => $composableBuilder(
    column: $table.completedDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentDay => $composableBuilder(
    column: $table.currentDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $NovenaTrackersOrderingComposer
    extends Composer<_$BibleDatabase, NovenaTrackers> {
  $NovenaTrackersOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get novenaId => $composableBuilder(
    column: $table.novenaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get intention => $composableBuilder(
    column: $table.intention,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get completedDays => $composableBuilder(
    column: $table.completedDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentDay => $composableBuilder(
    column: $table.currentDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $NovenaTrackersAnnotationComposer
    extends Composer<_$BibleDatabase, NovenaTrackers> {
  $NovenaTrackersAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get novenaId =>
      $composableBuilder(column: $table.novenaId, builder: (column) => column);

  GeneratedColumn<String> get intention =>
      $composableBuilder(column: $table.intention, builder: (column) => column);

  GeneratedColumn<String> get completedDays => $composableBuilder(
    column: $table.completedDays,
    builder: (column) => column,
  );

  GeneratedColumn<int> get currentDay => $composableBuilder(
    column: $table.currentDay,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );
}

class $NovenaTrackersTableManager
    extends
        RootTableManager<
          _$BibleDatabase,
          NovenaTrackers,
          NovenaTracker,
          $NovenaTrackersFilterComposer,
          $NovenaTrackersOrderingComposer,
          $NovenaTrackersAnnotationComposer,
          $NovenaTrackersCreateCompanionBuilder,
          $NovenaTrackersUpdateCompanionBuilder,
          (
            NovenaTracker,
            BaseReferences<_$BibleDatabase, NovenaTrackers, NovenaTracker>,
          ),
          NovenaTracker,
          PrefetchHooks Function()
        > {
  $NovenaTrackersTableManager(_$BibleDatabase db, NovenaTrackers table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $NovenaTrackersFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $NovenaTrackersOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $NovenaTrackersAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> novenaId = const Value.absent(),
                Value<String> intention = const Value.absent(),
                Value<String> completedDays = const Value.absent(),
                Value<int> currentDay = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NovenaTrackersCompanion(
                novenaId: novenaId,
                intention: intention,
                completedDays: completedDays,
                currentDay: currentDay,
                startedAt: startedAt,
                updatedAt: updatedAt,
                completedAt: completedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String novenaId,
                Value<String> intention = const Value.absent(),
                Value<String> completedDays = const Value.absent(),
                Value<int> currentDay = const Value.absent(),
                required DateTime startedAt,
                required DateTime updatedAt,
                Value<DateTime?> completedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NovenaTrackersCompanion.insert(
                novenaId: novenaId,
                intention: intention,
                completedDays: completedDays,
                currentDay: currentDay,
                startedAt: startedAt,
                updatedAt: updatedAt,
                completedAt: completedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<NovenaTrackers, NovenaTracker>(table),
                  BaseReferences<
                    _$BibleDatabase,
                    NovenaTrackers,
                    NovenaTracker
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $NovenaTrackersProcessedTableManager =
    ProcessedTableManager<
      _$BibleDatabase,
      NovenaTrackers,
      NovenaTracker,
      $NovenaTrackersFilterComposer,
      $NovenaTrackersOrderingComposer,
      $NovenaTrackersAnnotationComposer,
      $NovenaTrackersCreateCompanionBuilder,
      $NovenaTrackersUpdateCompanionBuilder,
      (
        NovenaTracker,
        BaseReferences<_$BibleDatabase, NovenaTrackers, NovenaTracker>,
      ),
      NovenaTracker,
      PrefetchHooks Function()
    >;
typedef $ConscienceDraftsCreateCompanionBuilder =
    ConscienceDraftsCompanion Function({
      Value<int> id,
      Value<String> guideId,
      Value<String> timeSinceConfession,
      Value<String> responsesJson,
      Value<String> customItemsJson,
      Value<String> penanceNote,
      required DateTime updatedAt,
    });
typedef $ConscienceDraftsUpdateCompanionBuilder =
    ConscienceDraftsCompanion Function({
      Value<int> id,
      Value<String> guideId,
      Value<String> timeSinceConfession,
      Value<String> responsesJson,
      Value<String> customItemsJson,
      Value<String> penanceNote,
      Value<DateTime> updatedAt,
    });

class $ConscienceDraftsFilterComposer
    extends Composer<_$BibleDatabase, ConscienceDrafts> {
  $ConscienceDraftsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get guideId => $composableBuilder(
    column: $table.guideId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timeSinceConfession => $composableBuilder(
    column: $table.timeSinceConfession,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get responsesJson => $composableBuilder(
    column: $table.responsesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customItemsJson => $composableBuilder(
    column: $table.customItemsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get penanceNote => $composableBuilder(
    column: $table.penanceNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $ConscienceDraftsOrderingComposer
    extends Composer<_$BibleDatabase, ConscienceDrafts> {
  $ConscienceDraftsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get guideId => $composableBuilder(
    column: $table.guideId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timeSinceConfession => $composableBuilder(
    column: $table.timeSinceConfession,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get responsesJson => $composableBuilder(
    column: $table.responsesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customItemsJson => $composableBuilder(
    column: $table.customItemsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get penanceNote => $composableBuilder(
    column: $table.penanceNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ConscienceDraftsAnnotationComposer
    extends Composer<_$BibleDatabase, ConscienceDrafts> {
  $ConscienceDraftsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get guideId =>
      $composableBuilder(column: $table.guideId, builder: (column) => column);

  GeneratedColumn<String> get timeSinceConfession => $composableBuilder(
    column: $table.timeSinceConfession,
    builder: (column) => column,
  );

  GeneratedColumn<String> get responsesJson => $composableBuilder(
    column: $table.responsesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get customItemsJson => $composableBuilder(
    column: $table.customItemsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get penanceNote => $composableBuilder(
    column: $table.penanceNote,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $ConscienceDraftsTableManager
    extends
        RootTableManager<
          _$BibleDatabase,
          ConscienceDrafts,
          ConscienceDraft,
          $ConscienceDraftsFilterComposer,
          $ConscienceDraftsOrderingComposer,
          $ConscienceDraftsAnnotationComposer,
          $ConscienceDraftsCreateCompanionBuilder,
          $ConscienceDraftsUpdateCompanionBuilder,
          (
            ConscienceDraft,
            BaseReferences<_$BibleDatabase, ConscienceDrafts, ConscienceDraft>,
          ),
          ConscienceDraft,
          PrefetchHooks Function()
        > {
  $ConscienceDraftsTableManager(_$BibleDatabase db, ConscienceDrafts table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ConscienceDraftsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ConscienceDraftsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ConscienceDraftsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> guideId = const Value.absent(),
                Value<String> timeSinceConfession = const Value.absent(),
                Value<String> responsesJson = const Value.absent(),
                Value<String> customItemsJson = const Value.absent(),
                Value<String> penanceNote = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => ConscienceDraftsCompanion(
                id: id,
                guideId: guideId,
                timeSinceConfession: timeSinceConfession,
                responsesJson: responsesJson,
                customItemsJson: customItemsJson,
                penanceNote: penanceNote,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> guideId = const Value.absent(),
                Value<String> timeSinceConfession = const Value.absent(),
                Value<String> responsesJson = const Value.absent(),
                Value<String> customItemsJson = const Value.absent(),
                Value<String> penanceNote = const Value.absent(),
                required DateTime updatedAt,
              }) => ConscienceDraftsCompanion.insert(
                id: id,
                guideId: guideId,
                timeSinceConfession: timeSinceConfession,
                responsesJson: responsesJson,
                customItemsJson: customItemsJson,
                penanceNote: penanceNote,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<ConscienceDrafts, ConscienceDraft>(table),
                  BaseReferences<
                    _$BibleDatabase,
                    ConscienceDrafts,
                    ConscienceDraft
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ConscienceDraftsProcessedTableManager =
    ProcessedTableManager<
      _$BibleDatabase,
      ConscienceDrafts,
      ConscienceDraft,
      $ConscienceDraftsFilterComposer,
      $ConscienceDraftsOrderingComposer,
      $ConscienceDraftsAnnotationComposer,
      $ConscienceDraftsCreateCompanionBuilder,
      $ConscienceDraftsUpdateCompanionBuilder,
      (
        ConscienceDraft,
        BaseReferences<_$BibleDatabase, ConscienceDrafts, ConscienceDraft>,
      ),
      ConscienceDraft,
      PrefetchHooks Function()
    >;
typedef $$PrayersTableCreateCompanionBuilder =
    PrayersCompanion Function({
      Value<int> isarId,
      required String prayerId,
      required String defaultTitle,
      required String category,
      required int defaultOrder,
      required bool hasAmen,
      required String hash,
      Value<List<LocalizedTranslations>?> localizedTranslations,
    });
typedef $$PrayersTableUpdateCompanionBuilder =
    PrayersCompanion Function({
      Value<int> isarId,
      Value<String> prayerId,
      Value<String> defaultTitle,
      Value<String> category,
      Value<int> defaultOrder,
      Value<bool> hasAmen,
      Value<String> hash,
      Value<List<LocalizedTranslations>?> localizedTranslations,
    });

class $$PrayersTableFilterComposer
    extends Composer<_$BibleDatabase, $PrayersTable> {
  $$PrayersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get isarId => $composableBuilder(
    column: $table.isarId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prayerId => $composableBuilder(
    column: $table.prayerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultTitle => $composableBuilder(
    column: $table.defaultTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get defaultOrder => $composableBuilder(
    column: $table.defaultOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasAmen => $composableBuilder(
    column: $table.hasAmen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hash => $composableBuilder(
    column: $table.hash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<
    List<LocalizedTranslations>?,
    List<LocalizedTranslations>,
    String
  >
  get localizedTranslations => $composableBuilder(
    column: $table.localizedTranslations,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$PrayersTableOrderingComposer
    extends Composer<_$BibleDatabase, $PrayersTable> {
  $$PrayersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get isarId => $composableBuilder(
    column: $table.isarId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prayerId => $composableBuilder(
    column: $table.prayerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultTitle => $composableBuilder(
    column: $table.defaultTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get defaultOrder => $composableBuilder(
    column: $table.defaultOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasAmen => $composableBuilder(
    column: $table.hasAmen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hash => $composableBuilder(
    column: $table.hash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localizedTranslations => $composableBuilder(
    column: $table.localizedTranslations,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PrayersTableAnnotationComposer
    extends Composer<_$BibleDatabase, $PrayersTable> {
  $$PrayersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get isarId =>
      $composableBuilder(column: $table.isarId, builder: (column) => column);

  GeneratedColumn<String> get prayerId =>
      $composableBuilder(column: $table.prayerId, builder: (column) => column);

  GeneratedColumn<String> get defaultTitle => $composableBuilder(
    column: $table.defaultTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<int> get defaultOrder => $composableBuilder(
    column: $table.defaultOrder,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasAmen =>
      $composableBuilder(column: $table.hasAmen, builder: (column) => column);

  GeneratedColumn<String> get hash =>
      $composableBuilder(column: $table.hash, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<LocalizedTranslations>?, String>
  get localizedTranslations => $composableBuilder(
    column: $table.localizedTranslations,
    builder: (column) => column,
  );
}

class $$PrayersTableTableManager
    extends
        RootTableManager<
          _$BibleDatabase,
          $PrayersTable,
          Prayer,
          $$PrayersTableFilterComposer,
          $$PrayersTableOrderingComposer,
          $$PrayersTableAnnotationComposer,
          $$PrayersTableCreateCompanionBuilder,
          $$PrayersTableUpdateCompanionBuilder,
          (Prayer, BaseReferences<_$BibleDatabase, $PrayersTable, Prayer>),
          Prayer,
          PrefetchHooks Function()
        > {
  $$PrayersTableTableManager(_$BibleDatabase db, $PrayersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PrayersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PrayersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PrayersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> isarId = const Value.absent(),
                Value<String> prayerId = const Value.absent(),
                Value<String> defaultTitle = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<int> defaultOrder = const Value.absent(),
                Value<bool> hasAmen = const Value.absent(),
                Value<String> hash = const Value.absent(),
                Value<List<LocalizedTranslations>?> localizedTranslations =
                    const Value.absent(),
              }) => PrayersCompanion(
                isarId: isarId,
                prayerId: prayerId,
                defaultTitle: defaultTitle,
                category: category,
                defaultOrder: defaultOrder,
                hasAmen: hasAmen,
                hash: hash,
                localizedTranslations: localizedTranslations,
              ),
          createCompanionCallback:
              ({
                Value<int> isarId = const Value.absent(),
                required String prayerId,
                required String defaultTitle,
                required String category,
                required int defaultOrder,
                required bool hasAmen,
                required String hash,
                Value<List<LocalizedTranslations>?> localizedTranslations =
                    const Value.absent(),
              }) => PrayersCompanion.insert(
                isarId: isarId,
                prayerId: prayerId,
                defaultTitle: defaultTitle,
                category: category,
                defaultOrder: defaultOrder,
                hasAmen: hasAmen,
                hash: hash,
                localizedTranslations: localizedTranslations,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PrayersTable, Prayer>(table),
                  BaseReferences<_$BibleDatabase, $PrayersTable, Prayer>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PrayersTableProcessedTableManager =
    ProcessedTableManager<
      _$BibleDatabase,
      $PrayersTable,
      Prayer,
      $$PrayersTableFilterComposer,
      $$PrayersTableOrderingComposer,
      $$PrayersTableAnnotationComposer,
      $$PrayersTableCreateCompanionBuilder,
      $$PrayersTableUpdateCompanionBuilder,
      (Prayer, BaseReferences<_$BibleDatabase, $PrayersTable, Prayer>),
      Prayer,
      PrefetchHooks Function()
    >;
typedef $$UserSettingsTableTableCreateCompanionBuilder =
    UserSettingsTableCompanion Function({
      Value<int> id,
      required String primaryLanguageCode,
      required String compareLanguageCode,
      required String primaryBibleTranslation,
      required String compareBibleTranslation,
      Value<List<PrayerVersionPreference>?> preferredVersions,
      Value<bool> hapticsEnabled,
      Value<String> appThemeModeCode,
      Value<bool> sundayNotificationsEnabled,
      Value<bool> showBibleTranslationSelectors,
      Value<String> bibleNumberingSystemCode,
      Value<int> prayerCatalogVersion,
      Value<int> lastBibleBookNumber,
      Value<int> lastBibleChapter,
      Value<bool> missalReadingsOnly,
      Value<List<String>?> missalHiddenPrayers,
      Value<bool> angelusReminderEnabled,
      Value<bool> angelusMorningEnabled,
      Value<bool> angelusMiddayEnabled,
      Value<bool> angelusEveningEnabled,
      Value<bool> rosaryReminderEnabled,
      Value<int> rosaryReminderHour,
      Value<int> rosaryReminderMinute,
      Value<bool> morningPrayerReminderEnabled,
      Value<int> morningPrayerReminderHour,
      Value<int> morningPrayerReminderMinute,
      Value<bool> nightPrayerReminderEnabled,
      Value<int> nightPrayerReminderHour,
      Value<int> nightPrayerReminderMinute,
      Value<bool> novenaReminderEnabled,
      Value<int> novenaReminderHour,
      Value<int> novenaReminderMinute,
      Value<List<BibleRibbonBookmark>?> bibleRibbons,
      Value<double> fontSize,
    });
typedef $$UserSettingsTableTableUpdateCompanionBuilder =
    UserSettingsTableCompanion Function({
      Value<int> id,
      Value<String> primaryLanguageCode,
      Value<String> compareLanguageCode,
      Value<String> primaryBibleTranslation,
      Value<String> compareBibleTranslation,
      Value<List<PrayerVersionPreference>?> preferredVersions,
      Value<bool> hapticsEnabled,
      Value<String> appThemeModeCode,
      Value<bool> sundayNotificationsEnabled,
      Value<bool> showBibleTranslationSelectors,
      Value<String> bibleNumberingSystemCode,
      Value<int> prayerCatalogVersion,
      Value<int> lastBibleBookNumber,
      Value<int> lastBibleChapter,
      Value<bool> missalReadingsOnly,
      Value<List<String>?> missalHiddenPrayers,
      Value<bool> angelusReminderEnabled,
      Value<bool> angelusMorningEnabled,
      Value<bool> angelusMiddayEnabled,
      Value<bool> angelusEveningEnabled,
      Value<bool> rosaryReminderEnabled,
      Value<int> rosaryReminderHour,
      Value<int> rosaryReminderMinute,
      Value<bool> morningPrayerReminderEnabled,
      Value<int> morningPrayerReminderHour,
      Value<int> morningPrayerReminderMinute,
      Value<bool> nightPrayerReminderEnabled,
      Value<int> nightPrayerReminderHour,
      Value<int> nightPrayerReminderMinute,
      Value<bool> novenaReminderEnabled,
      Value<int> novenaReminderHour,
      Value<int> novenaReminderMinute,
      Value<List<BibleRibbonBookmark>?> bibleRibbons,
      Value<double> fontSize,
    });

class $$UserSettingsTableTableFilterComposer
    extends Composer<_$BibleDatabase, $UserSettingsTableTable> {
  $$UserSettingsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get primaryLanguageCode => $composableBuilder(
    column: $table.primaryLanguageCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get compareLanguageCode => $composableBuilder(
    column: $table.compareLanguageCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get primaryBibleTranslation => $composableBuilder(
    column: $table.primaryBibleTranslation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get compareBibleTranslation => $composableBuilder(
    column: $table.compareBibleTranslation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<
    List<PrayerVersionPreference>?,
    List<PrayerVersionPreference>,
    String
  >
  get preferredVersions => $composableBuilder(
    column: $table.preferredVersions,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get hapticsEnabled => $composableBuilder(
    column: $table.hapticsEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get appThemeModeCode => $composableBuilder(
    column: $table.appThemeModeCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get sundayNotificationsEnabled => $composableBuilder(
    column: $table.sundayNotificationsEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get showBibleTranslationSelectors => $composableBuilder(
    column: $table.showBibleTranslationSelectors,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bibleNumberingSystemCode => $composableBuilder(
    column: $table.bibleNumberingSystemCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get prayerCatalogVersion => $composableBuilder(
    column: $table.prayerCatalogVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastBibleBookNumber => $composableBuilder(
    column: $table.lastBibleBookNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastBibleChapter => $composableBuilder(
    column: $table.lastBibleChapter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get missalReadingsOnly => $composableBuilder(
    column: $table.missalReadingsOnly,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>?, List<String>, String>
  get missalHiddenPrayers => $composableBuilder(
    column: $table.missalHiddenPrayers,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get angelusReminderEnabled => $composableBuilder(
    column: $table.angelusReminderEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get angelusMorningEnabled => $composableBuilder(
    column: $table.angelusMorningEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get angelusMiddayEnabled => $composableBuilder(
    column: $table.angelusMiddayEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get angelusEveningEnabled => $composableBuilder(
    column: $table.angelusEveningEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get rosaryReminderEnabled => $composableBuilder(
    column: $table.rosaryReminderEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rosaryReminderHour => $composableBuilder(
    column: $table.rosaryReminderHour,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rosaryReminderMinute => $composableBuilder(
    column: $table.rosaryReminderMinute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get morningPrayerReminderEnabled => $composableBuilder(
    column: $table.morningPrayerReminderEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get morningPrayerReminderHour => $composableBuilder(
    column: $table.morningPrayerReminderHour,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get morningPrayerReminderMinute => $composableBuilder(
    column: $table.morningPrayerReminderMinute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get nightPrayerReminderEnabled => $composableBuilder(
    column: $table.nightPrayerReminderEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nightPrayerReminderHour => $composableBuilder(
    column: $table.nightPrayerReminderHour,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nightPrayerReminderMinute => $composableBuilder(
    column: $table.nightPrayerReminderMinute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get novenaReminderEnabled => $composableBuilder(
    column: $table.novenaReminderEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get novenaReminderHour => $composableBuilder(
    column: $table.novenaReminderHour,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get novenaReminderMinute => $composableBuilder(
    column: $table.novenaReminderMinute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<
    List<BibleRibbonBookmark>?,
    List<BibleRibbonBookmark>,
    String
  >
  get bibleRibbons => $composableBuilder(
    column: $table.bibleRibbons,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<double> get fontSize => $composableBuilder(
    column: $table.fontSize,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UserSettingsTableTableOrderingComposer
    extends Composer<_$BibleDatabase, $UserSettingsTableTable> {
  $$UserSettingsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get primaryLanguageCode => $composableBuilder(
    column: $table.primaryLanguageCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get compareLanguageCode => $composableBuilder(
    column: $table.compareLanguageCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get primaryBibleTranslation => $composableBuilder(
    column: $table.primaryBibleTranslation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get compareBibleTranslation => $composableBuilder(
    column: $table.compareBibleTranslation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get preferredVersions => $composableBuilder(
    column: $table.preferredVersions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hapticsEnabled => $composableBuilder(
    column: $table.hapticsEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get appThemeModeCode => $composableBuilder(
    column: $table.appThemeModeCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sundayNotificationsEnabled => $composableBuilder(
    column: $table.sundayNotificationsEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get showBibleTranslationSelectors => $composableBuilder(
    column: $table.showBibleTranslationSelectors,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bibleNumberingSystemCode => $composableBuilder(
    column: $table.bibleNumberingSystemCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get prayerCatalogVersion => $composableBuilder(
    column: $table.prayerCatalogVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastBibleBookNumber => $composableBuilder(
    column: $table.lastBibleBookNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastBibleChapter => $composableBuilder(
    column: $table.lastBibleChapter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get missalReadingsOnly => $composableBuilder(
    column: $table.missalReadingsOnly,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get missalHiddenPrayers => $composableBuilder(
    column: $table.missalHiddenPrayers,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get angelusReminderEnabled => $composableBuilder(
    column: $table.angelusReminderEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get angelusMorningEnabled => $composableBuilder(
    column: $table.angelusMorningEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get angelusMiddayEnabled => $composableBuilder(
    column: $table.angelusMiddayEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get angelusEveningEnabled => $composableBuilder(
    column: $table.angelusEveningEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get rosaryReminderEnabled => $composableBuilder(
    column: $table.rosaryReminderEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rosaryReminderHour => $composableBuilder(
    column: $table.rosaryReminderHour,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rosaryReminderMinute => $composableBuilder(
    column: $table.rosaryReminderMinute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get morningPrayerReminderEnabled => $composableBuilder(
    column: $table.morningPrayerReminderEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get morningPrayerReminderHour => $composableBuilder(
    column: $table.morningPrayerReminderHour,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get morningPrayerReminderMinute => $composableBuilder(
    column: $table.morningPrayerReminderMinute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get nightPrayerReminderEnabled => $composableBuilder(
    column: $table.nightPrayerReminderEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nightPrayerReminderHour => $composableBuilder(
    column: $table.nightPrayerReminderHour,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nightPrayerReminderMinute => $composableBuilder(
    column: $table.nightPrayerReminderMinute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get novenaReminderEnabled => $composableBuilder(
    column: $table.novenaReminderEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get novenaReminderHour => $composableBuilder(
    column: $table.novenaReminderHour,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get novenaReminderMinute => $composableBuilder(
    column: $table.novenaReminderMinute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bibleRibbons => $composableBuilder(
    column: $table.bibleRibbons,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fontSize => $composableBuilder(
    column: $table.fontSize,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserSettingsTableTableAnnotationComposer
    extends Composer<_$BibleDatabase, $UserSettingsTableTable> {
  $$UserSettingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get primaryLanguageCode => $composableBuilder(
    column: $table.primaryLanguageCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get compareLanguageCode => $composableBuilder(
    column: $table.compareLanguageCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get primaryBibleTranslation => $composableBuilder(
    column: $table.primaryBibleTranslation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get compareBibleTranslation => $composableBuilder(
    column: $table.compareBibleTranslation,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<List<PrayerVersionPreference>?, String>
  get preferredVersions => $composableBuilder(
    column: $table.preferredVersions,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hapticsEnabled => $composableBuilder(
    column: $table.hapticsEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get appThemeModeCode => $composableBuilder(
    column: $table.appThemeModeCode,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get sundayNotificationsEnabled => $composableBuilder(
    column: $table.sundayNotificationsEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get showBibleTranslationSelectors => $composableBuilder(
    column: $table.showBibleTranslationSelectors,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bibleNumberingSystemCode => $composableBuilder(
    column: $table.bibleNumberingSystemCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get prayerCatalogVersion => $composableBuilder(
    column: $table.prayerCatalogVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastBibleBookNumber => $composableBuilder(
    column: $table.lastBibleBookNumber,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastBibleChapter => $composableBuilder(
    column: $table.lastBibleChapter,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get missalReadingsOnly => $composableBuilder(
    column: $table.missalReadingsOnly,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<List<String>?, String>
  get missalHiddenPrayers => $composableBuilder(
    column: $table.missalHiddenPrayers,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get angelusReminderEnabled => $composableBuilder(
    column: $table.angelusReminderEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get angelusMorningEnabled => $composableBuilder(
    column: $table.angelusMorningEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get angelusMiddayEnabled => $composableBuilder(
    column: $table.angelusMiddayEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get angelusEveningEnabled => $composableBuilder(
    column: $table.angelusEveningEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get rosaryReminderEnabled => $composableBuilder(
    column: $table.rosaryReminderEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get rosaryReminderHour => $composableBuilder(
    column: $table.rosaryReminderHour,
    builder: (column) => column,
  );

  GeneratedColumn<int> get rosaryReminderMinute => $composableBuilder(
    column: $table.rosaryReminderMinute,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get morningPrayerReminderEnabled => $composableBuilder(
    column: $table.morningPrayerReminderEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get morningPrayerReminderHour => $composableBuilder(
    column: $table.morningPrayerReminderHour,
    builder: (column) => column,
  );

  GeneratedColumn<int> get morningPrayerReminderMinute => $composableBuilder(
    column: $table.morningPrayerReminderMinute,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get nightPrayerReminderEnabled => $composableBuilder(
    column: $table.nightPrayerReminderEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get nightPrayerReminderHour => $composableBuilder(
    column: $table.nightPrayerReminderHour,
    builder: (column) => column,
  );

  GeneratedColumn<int> get nightPrayerReminderMinute => $composableBuilder(
    column: $table.nightPrayerReminderMinute,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get novenaReminderEnabled => $composableBuilder(
    column: $table.novenaReminderEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get novenaReminderHour => $composableBuilder(
    column: $table.novenaReminderHour,
    builder: (column) => column,
  );

  GeneratedColumn<int> get novenaReminderMinute => $composableBuilder(
    column: $table.novenaReminderMinute,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<List<BibleRibbonBookmark>?, String>
  get bibleRibbons => $composableBuilder(
    column: $table.bibleRibbons,
    builder: (column) => column,
  );

  GeneratedColumn<double> get fontSize =>
      $composableBuilder(column: $table.fontSize, builder: (column) => column);
}

class $$UserSettingsTableTableTableManager
    extends
        RootTableManager<
          _$BibleDatabase,
          $UserSettingsTableTable,
          UserSettings,
          $$UserSettingsTableTableFilterComposer,
          $$UserSettingsTableTableOrderingComposer,
          $$UserSettingsTableTableAnnotationComposer,
          $$UserSettingsTableTableCreateCompanionBuilder,
          $$UserSettingsTableTableUpdateCompanionBuilder,
          (
            UserSettings,
            BaseReferences<
              _$BibleDatabase,
              $UserSettingsTableTable,
              UserSettings
            >,
          ),
          UserSettings,
          PrefetchHooks Function()
        > {
  $$UserSettingsTableTableTableManager(
    _$BibleDatabase db,
    $UserSettingsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserSettingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserSettingsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserSettingsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> primaryLanguageCode = const Value.absent(),
                Value<String> compareLanguageCode = const Value.absent(),
                Value<String> primaryBibleTranslation = const Value.absent(),
                Value<String> compareBibleTranslation = const Value.absent(),
                Value<List<PrayerVersionPreference>?> preferredVersions =
                    const Value.absent(),
                Value<bool> hapticsEnabled = const Value.absent(),
                Value<String> appThemeModeCode = const Value.absent(),
                Value<bool> sundayNotificationsEnabled = const Value.absent(),
                Value<bool> showBibleTranslationSelectors =
                    const Value.absent(),
                Value<String> bibleNumberingSystemCode = const Value.absent(),
                Value<int> prayerCatalogVersion = const Value.absent(),
                Value<int> lastBibleBookNumber = const Value.absent(),
                Value<int> lastBibleChapter = const Value.absent(),
                Value<bool> missalReadingsOnly = const Value.absent(),
                Value<List<String>?> missalHiddenPrayers = const Value.absent(),
                Value<bool> angelusReminderEnabled = const Value.absent(),
                Value<bool> angelusMorningEnabled = const Value.absent(),
                Value<bool> angelusMiddayEnabled = const Value.absent(),
                Value<bool> angelusEveningEnabled = const Value.absent(),
                Value<bool> rosaryReminderEnabled = const Value.absent(),
                Value<int> rosaryReminderHour = const Value.absent(),
                Value<int> rosaryReminderMinute = const Value.absent(),
                Value<bool> morningPrayerReminderEnabled = const Value.absent(),
                Value<int> morningPrayerReminderHour = const Value.absent(),
                Value<int> morningPrayerReminderMinute = const Value.absent(),
                Value<bool> nightPrayerReminderEnabled = const Value.absent(),
                Value<int> nightPrayerReminderHour = const Value.absent(),
                Value<int> nightPrayerReminderMinute = const Value.absent(),
                Value<bool> novenaReminderEnabled = const Value.absent(),
                Value<int> novenaReminderHour = const Value.absent(),
                Value<int> novenaReminderMinute = const Value.absent(),
                Value<List<BibleRibbonBookmark>?> bibleRibbons =
                    const Value.absent(),
                Value<double> fontSize = const Value.absent(),
              }) => UserSettingsTableCompanion(
                id: id,
                primaryLanguageCode: primaryLanguageCode,
                compareLanguageCode: compareLanguageCode,
                primaryBibleTranslation: primaryBibleTranslation,
                compareBibleTranslation: compareBibleTranslation,
                preferredVersions: preferredVersions,
                hapticsEnabled: hapticsEnabled,
                appThemeModeCode: appThemeModeCode,
                sundayNotificationsEnabled: sundayNotificationsEnabled,
                showBibleTranslationSelectors: showBibleTranslationSelectors,
                bibleNumberingSystemCode: bibleNumberingSystemCode,
                prayerCatalogVersion: prayerCatalogVersion,
                lastBibleBookNumber: lastBibleBookNumber,
                lastBibleChapter: lastBibleChapter,
                missalReadingsOnly: missalReadingsOnly,
                missalHiddenPrayers: missalHiddenPrayers,
                angelusReminderEnabled: angelusReminderEnabled,
                angelusMorningEnabled: angelusMorningEnabled,
                angelusMiddayEnabled: angelusMiddayEnabled,
                angelusEveningEnabled: angelusEveningEnabled,
                rosaryReminderEnabled: rosaryReminderEnabled,
                rosaryReminderHour: rosaryReminderHour,
                rosaryReminderMinute: rosaryReminderMinute,
                morningPrayerReminderEnabled: morningPrayerReminderEnabled,
                morningPrayerReminderHour: morningPrayerReminderHour,
                morningPrayerReminderMinute: morningPrayerReminderMinute,
                nightPrayerReminderEnabled: nightPrayerReminderEnabled,
                nightPrayerReminderHour: nightPrayerReminderHour,
                nightPrayerReminderMinute: nightPrayerReminderMinute,
                novenaReminderEnabled: novenaReminderEnabled,
                novenaReminderHour: novenaReminderHour,
                novenaReminderMinute: novenaReminderMinute,
                bibleRibbons: bibleRibbons,
                fontSize: fontSize,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String primaryLanguageCode,
                required String compareLanguageCode,
                required String primaryBibleTranslation,
                required String compareBibleTranslation,
                Value<List<PrayerVersionPreference>?> preferredVersions =
                    const Value.absent(),
                Value<bool> hapticsEnabled = const Value.absent(),
                Value<String> appThemeModeCode = const Value.absent(),
                Value<bool> sundayNotificationsEnabled = const Value.absent(),
                Value<bool> showBibleTranslationSelectors =
                    const Value.absent(),
                Value<String> bibleNumberingSystemCode = const Value.absent(),
                Value<int> prayerCatalogVersion = const Value.absent(),
                Value<int> lastBibleBookNumber = const Value.absent(),
                Value<int> lastBibleChapter = const Value.absent(),
                Value<bool> missalReadingsOnly = const Value.absent(),
                Value<List<String>?> missalHiddenPrayers = const Value.absent(),
                Value<bool> angelusReminderEnabled = const Value.absent(),
                Value<bool> angelusMorningEnabled = const Value.absent(),
                Value<bool> angelusMiddayEnabled = const Value.absent(),
                Value<bool> angelusEveningEnabled = const Value.absent(),
                Value<bool> rosaryReminderEnabled = const Value.absent(),
                Value<int> rosaryReminderHour = const Value.absent(),
                Value<int> rosaryReminderMinute = const Value.absent(),
                Value<bool> morningPrayerReminderEnabled = const Value.absent(),
                Value<int> morningPrayerReminderHour = const Value.absent(),
                Value<int> morningPrayerReminderMinute = const Value.absent(),
                Value<bool> nightPrayerReminderEnabled = const Value.absent(),
                Value<int> nightPrayerReminderHour = const Value.absent(),
                Value<int> nightPrayerReminderMinute = const Value.absent(),
                Value<bool> novenaReminderEnabled = const Value.absent(),
                Value<int> novenaReminderHour = const Value.absent(),
                Value<int> novenaReminderMinute = const Value.absent(),
                Value<List<BibleRibbonBookmark>?> bibleRibbons =
                    const Value.absent(),
                Value<double> fontSize = const Value.absent(),
              }) => UserSettingsTableCompanion.insert(
                id: id,
                primaryLanguageCode: primaryLanguageCode,
                compareLanguageCode: compareLanguageCode,
                primaryBibleTranslation: primaryBibleTranslation,
                compareBibleTranslation: compareBibleTranslation,
                preferredVersions: preferredVersions,
                hapticsEnabled: hapticsEnabled,
                appThemeModeCode: appThemeModeCode,
                sundayNotificationsEnabled: sundayNotificationsEnabled,
                showBibleTranslationSelectors: showBibleTranslationSelectors,
                bibleNumberingSystemCode: bibleNumberingSystemCode,
                prayerCatalogVersion: prayerCatalogVersion,
                lastBibleBookNumber: lastBibleBookNumber,
                lastBibleChapter: lastBibleChapter,
                missalReadingsOnly: missalReadingsOnly,
                missalHiddenPrayers: missalHiddenPrayers,
                angelusReminderEnabled: angelusReminderEnabled,
                angelusMorningEnabled: angelusMorningEnabled,
                angelusMiddayEnabled: angelusMiddayEnabled,
                angelusEveningEnabled: angelusEveningEnabled,
                rosaryReminderEnabled: rosaryReminderEnabled,
                rosaryReminderHour: rosaryReminderHour,
                rosaryReminderMinute: rosaryReminderMinute,
                morningPrayerReminderEnabled: morningPrayerReminderEnabled,
                morningPrayerReminderHour: morningPrayerReminderHour,
                morningPrayerReminderMinute: morningPrayerReminderMinute,
                nightPrayerReminderEnabled: nightPrayerReminderEnabled,
                nightPrayerReminderHour: nightPrayerReminderHour,
                nightPrayerReminderMinute: nightPrayerReminderMinute,
                novenaReminderEnabled: novenaReminderEnabled,
                novenaReminderHour: novenaReminderHour,
                novenaReminderMinute: novenaReminderMinute,
                bibleRibbons: bibleRibbons,
                fontSize: fontSize,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserSettingsTableTable, UserSettings>(table),
                  BaseReferences<
                    _$BibleDatabase,
                    $UserSettingsTableTable,
                    UserSettings
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserSettingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$BibleDatabase,
      $UserSettingsTableTable,
      UserSettings,
      $$UserSettingsTableTableFilterComposer,
      $$UserSettingsTableTableOrderingComposer,
      $$UserSettingsTableTableAnnotationComposer,
      $$UserSettingsTableTableCreateCompanionBuilder,
      $$UserSettingsTableTableUpdateCompanionBuilder,
      (
        UserSettings,
        BaseReferences<_$BibleDatabase, $UserSettingsTableTable, UserSettings>,
      ),
      UserSettings,
      PrefetchHooks Function()
    >;

class $BibleDatabaseManager {
  final _$BibleDatabase _db;
  $BibleDatabaseManager(this._db);
  $BibleVersesTableManager get bibleVerses =>
      $BibleVersesTableManager(_db, _db.bibleVerses);
  $LectionaryReadingsTableManager get lectionaryReadings =>
      $LectionaryReadingsTableManager(_db, _db.lectionaryReadings);
  $FavoritePassagesTableManager get favoritePassages =>
      $FavoritePassagesTableManager(_db, _db.favoritePassages);
  $UserCommentsTableManager get userComments =>
      $UserCommentsTableManager(_db, _db.userComments);
  $LibraryBookmarksTableManager get libraryBookmarks =>
      $LibraryBookmarksTableManager(_db, _db.libraryBookmarks);
  $BookReadingPositionsTableManager get bookReadingPositions =>
      $BookReadingPositionsTableManager(_db, _db.bookReadingPositions);
  $LibraryRibbonsTableManager get libraryRibbons =>
      $LibraryRibbonsTableManager(_db, _db.libraryRibbons);
  $LibraryDeskBooksTableManager get libraryDeskBooks =>
      $LibraryDeskBooksTableManager(_db, _db.libraryDeskBooks);
  $NovenaTrackersTableManager get novenaTrackers =>
      $NovenaTrackersTableManager(_db, _db.novenaTrackers);
  $ConscienceDraftsTableManager get conscienceDrafts =>
      $ConscienceDraftsTableManager(_db, _db.conscienceDrafts);
  $$PrayersTableTableManager get prayers =>
      $$PrayersTableTableManager(_db, _db.prayers);
  $$UserSettingsTableTableTableManager get userSettingsTable =>
      $$UserSettingsTableTableTableManager(_db, _db.userSettingsTable);
}
