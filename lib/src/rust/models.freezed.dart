// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CustomTabIcon {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CustomTabIcon);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CustomTabIcon()';
}


}

/// @nodoc
class $CustomTabIconCopyWith<$Res>  {
$CustomTabIconCopyWith(CustomTabIcon _, $Res Function(CustomTabIcon) __);
}


/// Adds pattern-matching-related methods to [CustomTabIcon].
extension CustomTabIconPatterns on CustomTabIcon {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( CustomTabIcon_Lucide value)?  lucide,TResult Function( CustomTabIcon_Emoji value)?  emoji,TResult Function( CustomTabIcon_Image value)?  image,required TResult orElse(),}){
final _that = this;
switch (_that) {
case CustomTabIcon_Lucide() when lucide != null:
return lucide(_that);case CustomTabIcon_Emoji() when emoji != null:
return emoji(_that);case CustomTabIcon_Image() when image != null:
return image(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( CustomTabIcon_Lucide value)  lucide,required TResult Function( CustomTabIcon_Emoji value)  emoji,required TResult Function( CustomTabIcon_Image value)  image,}){
final _that = this;
switch (_that) {
case CustomTabIcon_Lucide():
return lucide(_that);case CustomTabIcon_Emoji():
return emoji(_that);case CustomTabIcon_Image():
return image(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( CustomTabIcon_Lucide value)?  lucide,TResult? Function( CustomTabIcon_Emoji value)?  emoji,TResult? Function( CustomTabIcon_Image value)?  image,}){
final _that = this;
switch (_that) {
case CustomTabIcon_Lucide() when lucide != null:
return lucide(_that);case CustomTabIcon_Emoji() when emoji != null:
return emoji(_that);case CustomTabIcon_Image() when image != null:
return image(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( String name)?  lucide,TResult Function( String value)?  emoji,TResult Function( String dataUrl)?  image,required TResult orElse(),}) {final _that = this;
switch (_that) {
case CustomTabIcon_Lucide() when lucide != null:
return lucide(_that.name);case CustomTabIcon_Emoji() when emoji != null:
return emoji(_that.value);case CustomTabIcon_Image() when image != null:
return image(_that.dataUrl);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( String name)  lucide,required TResult Function( String value)  emoji,required TResult Function( String dataUrl)  image,}) {final _that = this;
switch (_that) {
case CustomTabIcon_Lucide():
return lucide(_that.name);case CustomTabIcon_Emoji():
return emoji(_that.value);case CustomTabIcon_Image():
return image(_that.dataUrl);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( String name)?  lucide,TResult? Function( String value)?  emoji,TResult? Function( String dataUrl)?  image,}) {final _that = this;
switch (_that) {
case CustomTabIcon_Lucide() when lucide != null:
return lucide(_that.name);case CustomTabIcon_Emoji() when emoji != null:
return emoji(_that.value);case CustomTabIcon_Image() when image != null:
return image(_that.dataUrl);case _:
  return null;

}
}

}

/// @nodoc


class CustomTabIcon_Lucide extends CustomTabIcon {
  const CustomTabIcon_Lucide({required this.name}): super._();
  

 final  String name;

/// Create a copy of CustomTabIcon
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CustomTabIcon_LucideCopyWith<CustomTabIcon_Lucide> get copyWith => _$CustomTabIcon_LucideCopyWithImpl<CustomTabIcon_Lucide>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CustomTabIcon_Lucide&&(identical(other.name, name) || other.name == name));
}


@override
int get hashCode {
    return Object.hash(runtimeType,name);
}

@override
String toString() {
    return 'CustomTabIcon.lucide(name: $name)';
}


}

/// @nodoc
abstract mixin class $CustomTabIcon_LucideCopyWith<$Res> implements $CustomTabIconCopyWith<$Res> {
  factory $CustomTabIcon_LucideCopyWith(CustomTabIcon_Lucide value, $Res Function(CustomTabIcon_Lucide) _then) = _$CustomTabIcon_LucideCopyWithImpl;
@useResult
$Res call({
 String name
});




}
/// @nodoc
class _$CustomTabIcon_LucideCopyWithImpl<$Res>
    implements $CustomTabIcon_LucideCopyWith<$Res> {
  _$CustomTabIcon_LucideCopyWithImpl(this._self, this._then);

  final CustomTabIcon_Lucide _self;
  final $Res Function(CustomTabIcon_Lucide) _then;

/// Create a copy of CustomTabIcon
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? name = null,}) {
  return _then(CustomTabIcon_Lucide(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class CustomTabIcon_Emoji extends CustomTabIcon {
  const CustomTabIcon_Emoji({required this.value}): super._();
  

 final  String value;

/// Create a copy of CustomTabIcon
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CustomTabIcon_EmojiCopyWith<CustomTabIcon_Emoji> get copyWith => _$CustomTabIcon_EmojiCopyWithImpl<CustomTabIcon_Emoji>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CustomTabIcon_Emoji&&(identical(other.value, value) || other.value == value));
}


@override
int get hashCode {
    return Object.hash(runtimeType,value);
}

@override
String toString() {
    return 'CustomTabIcon.emoji(value: $value)';
}


}

/// @nodoc
abstract mixin class $CustomTabIcon_EmojiCopyWith<$Res> implements $CustomTabIconCopyWith<$Res> {
  factory $CustomTabIcon_EmojiCopyWith(CustomTabIcon_Emoji value, $Res Function(CustomTabIcon_Emoji) _then) = _$CustomTabIcon_EmojiCopyWithImpl;
@useResult
$Res call({
 String value
});




}
/// @nodoc
class _$CustomTabIcon_EmojiCopyWithImpl<$Res>
    implements $CustomTabIcon_EmojiCopyWith<$Res> {
  _$CustomTabIcon_EmojiCopyWithImpl(this._self, this._then);

  final CustomTabIcon_Emoji _self;
  final $Res Function(CustomTabIcon_Emoji) _then;

/// Create a copy of CustomTabIcon
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? value = null,}) {
  return _then(CustomTabIcon_Emoji(
value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class CustomTabIcon_Image extends CustomTabIcon {
  const CustomTabIcon_Image({required this.dataUrl}): super._();
  

 final  String dataUrl;

/// Create a copy of CustomTabIcon
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CustomTabIcon_ImageCopyWith<CustomTabIcon_Image> get copyWith => _$CustomTabIcon_ImageCopyWithImpl<CustomTabIcon_Image>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CustomTabIcon_Image&&(identical(other.dataUrl, dataUrl) || other.dataUrl == dataUrl));
}


@override
int get hashCode {
    return Object.hash(runtimeType,dataUrl);
}

@override
String toString() {
    return 'CustomTabIcon.image(dataUrl: $dataUrl)';
}


}

/// @nodoc
abstract mixin class $CustomTabIcon_ImageCopyWith<$Res> implements $CustomTabIconCopyWith<$Res> {
  factory $CustomTabIcon_ImageCopyWith(CustomTabIcon_Image value, $Res Function(CustomTabIcon_Image) _then) = _$CustomTabIcon_ImageCopyWithImpl;
@useResult
$Res call({
 String dataUrl
});




}
/// @nodoc
class _$CustomTabIcon_ImageCopyWithImpl<$Res>
    implements $CustomTabIcon_ImageCopyWith<$Res> {
  _$CustomTabIcon_ImageCopyWithImpl(this._self, this._then);

  final CustomTabIcon_Image _self;
  final $Res Function(CustomTabIcon_Image) _then;

/// Create a copy of CustomTabIcon
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? dataUrl = null,}) {
  return _then(CustomTabIcon_Image(
dataUrl: null == dataUrl ? _self.dataUrl : dataUrl // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
