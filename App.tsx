import { useState } from 'react';
import { Button, StyleSheet, Text, View } from 'react-native';
import { SafeAreaProvider } from 'react-native-safe-area-context';
import { ScreenStack, ScreenStackItem } from 'react-native-screens';

// Each variant mounts a native stack after a tap, so its toolbar attaches after the window's initial
// insets dispatch. On the measured screen ("Header title") the button flips the header's
// `disableTopInsetApplication` (native `consumeTopInset`). Expected: with the top inset disabled the
// header has no status-bar padding, on every toggle.
type Variant = 'flat' | 'nested' | 'push' | 'nested-push' | 'show-header';
const VARIANTS: Variant[] = ['flat', 'nested', 'push', 'nested-push', 'show-header'];

function Toggle({ disabled, toggles, onToggle }: { disabled: boolean; toggles: number; onToggle: () => void }) {
  return (
    <View style={styles.content}>
      <Text style={styles.text}>{`disableTopInsetApplication: ${disabled} (toggles: ${toggles})`}</Text>
      <Button title='Toggle top inset' onPress={onToggle} />
    </View>
  );
}

function Measured({ variant }: { variant: Variant }) {
  const [disabled, setDisabled] = useState(false);
  const [toggles, setToggles] = useState(0);
  const [pushed, setPushed] = useState(false);
  const [headerShown, setHeaderShown] = useState(false);
  const onToggle = () => {
    setDisabled((value) => !value);
    setToggles((count) => count + 1);
  };
  const measured = (hidden = false) => (
    <ScreenStackItem
      key='measured'
      screenId='measured'
      style={StyleSheet.absoluteFill}
      headerConfig={{ title: 'Header title', hidden, disableTopInsetApplication: disabled }}
    >
      {hidden ? (
        <View style={styles.content}>
          <Button title='Show header' onPress={() => setHeaderShown(true)} />
        </View>
      ) : (
        <Toggle disabled={disabled} toggles={toggles} onToggle={onToggle} />
      )}
    </ScreenStackItem>
  );
  const first = (
    <ScreenStackItem key='first' screenId='first' style={StyleSheet.absoluteFill} headerConfig={{ title: 'First' }}>
      <View style={styles.content}>
        <Button title='Push second screen' onPress={() => setPushed(true)} />
      </View>
    </ScreenStackItem>
  );
  const inner =
    variant === 'push' || variant === 'nested-push' ? (
      <ScreenStack style={styles.fill}>{pushed ? [first, measured()] : [first]}</ScreenStack>
    ) : (
      <ScreenStack style={styles.fill}>{measured(variant === 'show-header' && !headerShown)}</ScreenStack>
    );
  if (variant === 'nested' || variant === 'nested-push') {
    return (
      <ScreenStack style={styles.fill}>
        <ScreenStackItem screenId='outer' style={StyleSheet.absoluteFill} headerConfig={{ hidden: true }}>
          {inner}
        </ScreenStackItem>
      </ScreenStack>
    );
  }
  return inner;
}

export default function App() {
  const [variant, setVariant] = useState<Variant | null>(null);
  return (
    <SafeAreaProvider>
      {variant ? (
        <Measured variant={variant} />
      ) : (
        <View style={styles.content}>
          {VARIANTS.map((name) => (
            <Button key={name} title={`Variant ${name}`} onPress={() => setVariant(name)} />
          ))}
        </View>
      )}
    </SafeAreaProvider>
  );
}

const styles = StyleSheet.create({
  fill: { flex: 1 },
  content: { flex: 1, alignItems: 'center', justifyContent: 'center', gap: 16, backgroundColor: '#fff' },
  text: { fontSize: 16 },
});
