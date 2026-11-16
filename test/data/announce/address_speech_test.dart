import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/announce/address_speech.dart';

void main() {
  void table(String name, Map<String, String> cases) {
    group(name, () {
      cases.forEach((input, expected) {
        test('"$input" is spoken as "$expected"', () {
          expect(speakableAddress(input), expected);
        });
      });
    });
  }

  group('speakableAddress basics', () {
    test('an empty or blank address stays empty', () {
      expect(speakableAddress(''), '');
      expect(speakableAddress('   '), '');
      expect(speakableAddress(' , ,\n'), '');
    });

    test('whitespace is collapsed and newlines act as commas', () {
      expect(
        speakableAddress('  Main   Street \n Springfield '),
        'Main Street, Springfield',
      );
    });

    test('plain words pass through unchanged', () {
      expect(speakableAddress('Central Library'), 'Central Library');
    });

    test('is idempotent on already spoken text', () {
      const spoken = '9 05 Main Street, Springfield';
      expect(speakableAddress(spoken), spoken);
    });
  });

  table('street types', {
    '5 Oak Ave': '5 Oak Avenue',
    '5 Oak Ave.': '5 Oak Avenue',
    '5 Oak av': '5 Oak Avenue',
    '5 Oak Rd': '5 Oak Road',
    '5 Oak Blvd': '5 Oak Boulevard',
    '5 Oak Ln': '5 Oak Lane',
    '5 Oak Ct': '5 Oak Court',
    '5 Oak Pl': '5 Oak Place',
    '5 Oak Pkwy': '5 Oak Parkway',
    '5 Oak Sq': '5 Oak Square',
    '5 Oak Ter': '5 Oak Terrace',
    '5 Oak Cir': '5 Oak Circle',
    '5 Oak Hts': '5 Oak Heights',
    '5 Oak Dr': '5 Oak Drive',
    '5 Oak St': '5 Oak Street',
    'Hwy 101': 'Highway 101',
    '5 Oak ave': '5 Oak Avenue',
  });

  group('street types need a preceding word', () {
    test('a lone "Ct" stays', () {
      expect(speakableAddress('Ct'), 'Ct');
    });

    test('a type after a number stays ("5 Rd")', () {
      expect(speakableAddress('5 Rd, Town'), '5 Rd, Town');
    });

    test('uppercase CT before a ZIP is the state, not Court', () {
      expect(
        speakableAddress('5 Oak Ave, Hartford, CT 06103'),
        '5 Oak Avenue, Hartford, CT 0 6 1 0 3',
      );
    });
  });

  table('Saint versus Street', {
    '5 Main St': '5 Main Street',
    '5 Main St Apt 4': '5 Main Street Apartment 4',
    '5 Main St N': '5 Main Street North',
    'St Kilda Rd': 'Saint Kilda Road',
    'St. Johns Ave': 'Saint Johns Avenue',
    '12 St Louis': '12 Saint Louis',
    'Old St Johns Rd': 'Old Saint Johns Road',
    '5 St Marks Pl': '5 Saint Marks Place',
    // Ambiguous: left as written.
    'Main St Springfield': 'Main St Springfield',
  });

  table('Dr, Mt and Hwy', {
    '5 Oak Dr': '5 Oak Drive',
    '5 Oak Dr Apt 2': '5 Oak Drive Apartment 2',
    '5 Oak Dr N': '5 Oak Drive North',
    'Dr Smith Clinic': 'Dr Smith Clinic',
    'Mt Pleasant': 'Mount Pleasant',
    'Mt. Hood Hwy': 'Mount Hood Highway',
    'Mt': 'Mt',
  });

  table('directionals only when uppercase', () {
    return {
      '5 N Main St': '5 North Main Street',
      '5 S Main St': '5 South Main Street',
      '5 E Main St': '5 East Main Street',
      '5 W Main St': '5 West Main Street',
      '5 NE Main St': '5 Northeast Main Street',
      '5 NW Main St': '5 Northwest Main Street',
      '5 SE Main St': '5 Southeast Main Street',
      '5 SW Main St': '5 Southwest Main Street',
      '5 N. Main St': '5 North Main Street',
      'N Main St': 'North Main Street',
      '1600 Pennsylvania Ave NW': '1600 Pennsylvania Avenue Northwest',
      '1601 Pennsylvania Ave NW': '16 01 Pennsylvania Avenue Northwest',
      'Hwy 101 N': 'Highway 101 North',
      // Lowercase is a word, not a directional.
      '5 n main st': '5 n main Street',
      '5 w Main St': '5 w Main Street',
    };
  }());

  group('directionals do not clobber states', () {
    test('NE state code before a ZIP is untouched', () {
      expect(
        speakableAddress('5 Oak St, Omaha, NE 68102'),
        '5 Oak Street, Omaha, NE 6 8 1 0 2',
      );
    });

    test('a directional right after a unit word stays ("Apt E")', () {
      expect(speakableAddress('5 Oak St Apt E'), '5 Oak Street Apartment E');
    });
  });

  table('units and #', {
    '5 Oak St #4': '5 Oak Street unit 4',
    '5 Oak St #4B': '5 Oak Street unit 4 B',
    '5 Oak St # 4B': '5 Oak Street unit 4 B',
    '5 Oak St Apt 4B': '5 Oak Street Apartment 4 B',
    '5 Oak St Apt. 4': '5 Oak Street Apartment 4',
    '5 Oak St Ste 200': '5 Oak Street Suite 200',
    '5 Oak St Suite 200': '5 Oak Street Suite 200',
    '5 Oak St Unit 12': '5 Oak Street Unit 12',
    '5 Oak St Fl 3': '5 Oak Street Floor 3',
    '5 Oak St Floor 3': '5 Oak Street Floor 3',
    // Ordinals are never split.
    '5 Oak St Apt 3rd': '5 Oak Street Apartment 3rd',
  });

  group('Fl and FL', () {
    test('the state FL survives', () {
      expect(
        speakableAddress('5 Oak St, Orlando, FL 32801'),
        '5 Oak Street, Orlando, FL 3 2 8 0 1',
      );
    });

    test('Fl after an ordinal is Floor', () {
      expect(speakableAddress('5 Oak St, 3rd Fl'), '5 Oak Street, 3rd Floor');
    });
  });

  group('house numbers in pairs', () {
    final cases = <String, String>{
      '5 Main St': '5 Main Street',
      '42 Main St': '42 Main Street',
      '905 Main St': '9 05 Main Street',
      '123 Main St': '1 23 Main Street',
      '1234 Main St': '12 34 Main Street',
      '9051 Main St': '90 51 Main Street',
      '12345 Main St': '1 2 3 4 5 Main Street',
      '123456 Main St': '1 2 3 4 5 6 Main Street',
      // Round numbers are kept: speech says "one hundred", "twelve hundred".
      '100 Main St': '100 Main Street',
      '200 Main St': '200 Main Street',
      '1200 Main St': '1200 Main Street',
      '1000 Main St': '1000 Main Street',
      // A single letter suffix is kept apart.
      '123A Main St': '1 23 A Main Street',
      '5B Main St': '5 B Main Street',
    };
    cases.forEach((input, expected) {
      test('"$input" is spoken as "$expected"', () {
        expect(speakableAddress(input), expected);
      });
    });

    test('a lone number (nothing follows) is left alone', () {
      expect(speakableAddress('905'), '905');
    });

    test('a leading zero is left alone', () {
      expect(speakableAddress('0905 Main St'), '0905 Main Street');
    });

    test('only the first segment starts with a house number', () {
      expect(
        speakableAddress('Springfield Mall, 905 Main St'),
        'Springfield Mall, 905 Main Street',
      );
    });

    test('a leading unit segment hands the house number to the next one', () {
      expect(
        speakableAddress('Apt 4, 905 Main St'),
        'Apartment 4, 9 05 Main Street',
      );
    });
  });

  group('ZIP codes', () {
    test('a ZIP ending the address is read digit by digit', () {
      expect(
        speakableAddress('123 Main St, Springfield, IL 62704'),
        '1 23 Main Street, Springfield, IL 6 2 7 0 4',
      );
    });

    test('a ZIP+4 is read digit by digit without the dash', () {
      expect(
        speakableAddress('5 Main St, Springfield, IL 62704-1234'),
        '5 Main Street, Springfield, IL 6 2 7 0 4 1 2 3 4',
      );
    });

    test('a ZIP before a country is read digit by digit', () {
      expect(
        speakableAddress('5 Main St, Springfield, IL 62704, USA'),
        '5 Main Street, Springfield, IL 6 2 7 0 4, USA',
      );
    });

    test('a ZIP that is its own last segment is read digit by digit', () {
      expect(
        speakableAddress('5 Main St, Springfield, 62704'),
        '5 Main Street, Springfield, 6 2 7 0 4',
      );
    });

    test('a number in the middle is not a ZIP', () {
      expect(
        speakableAddress('62704 Main St, Springfield'),
        '6 2 7 0 4 Main Street, Springfield',
      );
    });
  });

  group('state codes are untouched', () {
    for (final state in ['IL', 'CA', 'TX', 'NY', 'WA', 'ON', 'BC']) {
      test('$state stays as written', () {
        expect(
          speakableAddress('5 Main St, Town, $state'),
          '5 Main Street, Town, $state',
        );
      });
    }
  });
}
