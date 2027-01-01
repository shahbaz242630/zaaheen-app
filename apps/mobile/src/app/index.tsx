import { resolveLocale } from '@zaaheen/shared';
import { useLocales } from 'expo-localization';
import { StyleSheet, Text } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { messages } from '../i18n/messages.ts';

export default function HomeScreen() {
  const locale = resolveLocale(useLocales().map(({ languageTag }) => languageTag));
  const text = messages[locale];

  return (
    <SafeAreaView style={styles.screen} testID="home-screen">
      {/* One line, shrinking to fit: large text on a small phone split the name in two. */}
      <Text accessibilityRole="header" adjustsFontSizeToFit numberOfLines={1} style={styles.title}>
        {text.appName}
      </Text>
      <Text style={styles.tagline}>{text.tagline}</Text>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, alignItems: 'center', justifyContent: 'center', gap: 12, padding: 24, backgroundColor: '#FFFFFF' },
  title: { fontSize: 32, fontWeight: '700', textAlign: 'center', color: '#111827' },
  tagline: { fontSize: 18, textAlign: 'center', color: '#374151' },
});
