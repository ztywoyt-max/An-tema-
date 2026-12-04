// Assinador mínimo compatível com a linha de comando do "apksigner" usada pelo Godot.
// Serve para exportar o APK onde o Android SDK (build-tools) não pode ser instalado.
// Usa a biblioteca oficial apksig (Apache 2.0). Assinaturas v1 + v2.
//
//   sign [--verbose] --ks <arquivo> --ks-pass pass:<senha> --ks-key-alias <alias>
//        [--key-pass pass:<senha>] [--out <saida>] <apk>
//   verify [--verbose] <apk>
//   --version
import com.android.apksig.ApkSigner;
import com.android.apksig.ApkVerifier;

import java.io.File;
import java.io.FileInputStream;
import java.nio.file.Files;
import java.nio.file.StandardCopyOption;
import java.security.KeyStore;
import java.security.PrivateKey;
import java.security.cert.Certificate;
import java.security.cert.X509Certificate;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

public class MiniApkSigner {
    static String pass(String v) {
        return v.startsWith("pass:") ? v.substring(5) : v;
    }

    public static void main(String[] args) throws Exception {
        if (args.length == 0 || args[0].equals("--version") || args[0].equals("version")) {
            System.out.println("0.9 (mini, apksig)");
            return;
        }
        String cmd = args[0];
        String ks = null, ksPass = "android", alias = null, keyPass = null, out = null, apk = null;
        boolean verbose = false;
        for (int i = 1; i < args.length; i++) {
            String a = args[i];
            switch (a) {
                case "--ks": ks = args[++i]; break;
                case "--ks-pass": ksPass = pass(args[++i]); break;
                case "--ks-key-alias": alias = args[++i]; break;
                case "--key-pass": keyPass = pass(args[++i]); break;
                case "--out": out = args[++i]; break;
                case "--verbose": case "-v": verbose = true; break;
                default:
                    if (a.startsWith("--")) {
                        // opções com valor que não afetam este assinador
                        if (i + 1 < args.length && !args[i + 1].startsWith("--") && i + 1 < args.length - 1) i++;
                    } else {
                        apk = a;
                    }
            }
        }
        if (apk == null) {
            System.err.println("APK não informado");
            System.exit(2);
        }
        File in = new File(apk);
        if (cmd.equals("verify")) {
            ApkVerifier.Result r = new ApkVerifier.Builder(in).build().verify();
            if (verbose) {
                System.out.println("Verifies");
                System.out.println("Verified using v1 scheme (JAR signing): " + r.isVerifiedUsingV1Scheme());
                System.out.println("Verified using v2 scheme (APK Signature Scheme v2): " + r.isVerifiedUsingV2Scheme());
            }
            if (!r.isVerified()) {
                for (ApkVerifier.IssueWithParams e : r.getErrors()) System.err.println("ERROR: " + e);
                System.exit(1);
            }
            return;
        }
        if (!cmd.equals("sign")) {
            System.err.println("Comando desconhecido: " + cmd);
            System.exit(2);
        }
        KeyStore store = KeyStore.getInstance(KeyStore.getDefaultType());
        try (FileInputStream f = new FileInputStream(ks)) {
            store.load(f, ksPass.toCharArray());
        } catch (Exception e) {
            store = KeyStore.getInstance("JKS");
            try (FileInputStream f = new FileInputStream(ks)) {
                store.load(f, ksPass.toCharArray());
            }
        }
        if (alias == null) alias = Collections.list(store.aliases()).get(0);
        PrivateKey key = (PrivateKey) store.getKey(alias, (keyPass != null ? keyPass : ksPass).toCharArray());
        List<X509Certificate> certs = new ArrayList<>();
        for (Certificate c : store.getCertificateChain(alias)) certs.add((X509Certificate) c);
        ApkSigner.SignerConfig cfg = new ApkSigner.SignerConfig.Builder("CERT", key, certs).build();
        File dst = out != null ? new File(out) : File.createTempFile("assinado", ".apk", in.getAbsoluteFile().getParentFile());
        try {
            new ApkSigner.Builder(Collections.singletonList(cfg))
                    .setInputApk(in).setOutputApk(dst)
                    .setV1SigningEnabled(true).setV2SigningEnabled(true)
                    .build().sign();
        } catch (Exception e) {
            if (out == null) dst.delete();
            throw e;
        }
        if (out == null) Files.move(dst.toPath(), in.toPath(), StandardCopyOption.REPLACE_EXISTING);
        if (verbose) System.out.println("Signed");
    }
}
