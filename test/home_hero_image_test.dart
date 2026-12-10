import 'package:flutter_test/flutter_test.dart';
import 'package:opendoors/Api/config.dart';
import 'package:opendoors/model/homedata_info.dart';

HomeData homeWithImage(dynamic image) => HomeData.fromJson({
      'home_hero_image': image,
      'show_add_property': 'Yes',
    });

void main() {
  test('existing home responses work without an admin background', () {
    final data = HomeDatatInfo.fromJson({
      'Result': 'true',
      'HomeData': {'currency': 'NGN', 'show_add_property': 'Yes'},
    });
    expect(data.homeData?.homeHeroImageUrl, isNull);
    expect(data.homeData?.currency, 'NGN');
    expect(data.homeData?.showAddProperty, 'Yes');
  });

  test('admin upload paths resolve against the media host, not user_api', () {
    expect(homeWithImage('uploads/home/hero.webp').homeHeroImageUrl,
        '${Config.imageUrl}uploads/home/hero.webp');
    expect(homeWithImage('/uploads/home/hero.webp').homeHeroImageUrl,
        '${Config.imageUrl}uploads/home/hero.webp');
  });

  test('absolute CDN URLs retain their image version query', () {
    const url = 'https://cdn.example.test/hero.webp?v=2&size=large';
    expect(homeWithImage(url).homeHeroImageUrl, url);
  });

  test('admin replacement uses the new URL and removal clears the image', () {
    final first = homeWithImage('uploads/home/hero-1.webp');
    final replacement = homeWithImage('uploads/home/hero-2.webp');
    expect(replacement.homeHeroImageUrl, isNot(first.homeHeroImageUrl));
    expect(homeWithImage(null).homeHeroImageUrl, isNull);
  });

  test('empty and malformed admin fields do not produce image requests', () {
    for (final value in [
      null,
      '',
      ' ',
      'null',
      ' NULL ',
      true,
      42,
      <String, dynamic>{}
    ]) {
      expect(homeWithImage(value).homeHeroImageUrl, isNull);
    }
    for (final value in [
      'file:///tmp/hero.png',
      'data:image/png;base64,AAAA',
      'javascript:alert(1)',
      'https://',
      'https://user:password@example.test/image.jpg'
    ]) {
      expect(homeWithImage(value).homeHeroImageUrl, isNull);
    }
  });

  test('upload paths with spaces are safely encoded', () {
    expect(homeWithImage(' uploads/home/home photo.webp ').homeHeroImageUrl,
        '${Config.imageUrl}uploads/home/home%20photo.webp');
  });

  test('serialization preserves the admin field and existing home data', () {
    final original = homeWithImage('uploads/home/hero.webp');
    final restored = HomeData.fromJson(original.toJson());
    expect(restored.homeHeroImageUrl, original.homeHeroImageUrl);
    expect(restored.showAddProperty, 'Yes');
  });
}
