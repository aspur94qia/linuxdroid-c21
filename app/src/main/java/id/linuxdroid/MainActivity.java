package id.linuxdroid;

import android.app.Activity;
import android.graphics.Color;
import android.os.Bundle;
import android.view.WindowManager;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.*;
import java.io.*;
import java.net.*;
import java.util.UUID;

public class MainActivity extends Activity {
  TextView log; Process p; volatile boolean dead;

  @Override protected void onCreate(Bundle b) {
    super.onCreate(b);
    getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    log = new TextView(this);
    log.setTextColor(Color.WHITE);
    log.setPadding(32, 64, 32, 32);
    log.setText("LinuxDroid\n\nMenyalakan...\n");
    ScrollView s = new ScrollView(this);
    s.setBackgroundColor(Color.BLACK);
    s.addView(log);
    setContentView(s);
    new Thread(this::boot).start();
  }

  void say(String t) { runOnUiThread(() -> log.append(t + "\n")); }

  void copy0(String name, File to) throws IOException {
    try (InputStream i = getAssets().open(name); OutputStream o = new FileOutputStream(to)) {
      byte[] buf = new byte[65536];
      int n;
      while ((n = i.read(buf)) > 0) o.write(buf, 0, n);
    }
  }

  void copy(String n, File to) throws IOException {
    File t = new File(to.getPath() + ".tmp");
    copy0(n, t);
    t.setExecutable(true);
    if (!t.renameTo(to)) throw new IOException("rename gagal");
  }

  void drain(Process x) {
    try (BufferedReader r = new BufferedReader(new InputStreamReader(x.getInputStream()))) {
      String l;
      while ((l = r.readLine()) != null) say(l);
    } catch (IOException e) { say(e.toString()); }
  }

  String pwFile() {
    try {
      File f = new File(getFilesDir(), "pw");
      if (!f.exists()) { try (FileWriter w = new FileWriter(f)) { w.write(UUID.randomUUID().toString().substring(0, 8)); } }
      try (BufferedReader r = new BufferedReader(new FileReader(f))) { return r.readLine(); }
    } catch (IOException e) { return "abcd1234"; }
  }

  boolean up() { try (Socket s = new Socket("127.0.0.1", 6080)) { return true; } catch (IOException e) { return false; } }


  void downloadRuntime(File dest) throws Exception {
    String tag = "mt5-v" + BuildConfig.VERSION_CODE;
    URL url = new URL("https://github.com/aspur94qia/linuxdroid-c21/releases/download/" + tag + "/runtime.tar.gz");
    HttpURLConnection conn = (HttpURLConnection) url.openConnection();
    conn.setConnectTimeout(20000);
    conn.setReadTimeout(30000);
    conn.setInstanceFollowRedirects(true);
    conn.setRequestProperty("User-Agent", "LinuxDroid-MT5");
    int code = conn.getResponseCode();
    if (code != 200) throw new IOException("Unduh runtime gagal: HTTP " + code);
    File tmp = new File(dest.getPath() + ".part");
    try (InputStream in = conn.getInputStream(); OutputStream out = new FileOutputStream(tmp)) {
      byte[] b = new byte[131072];
      int n;
      long total = 0;
      int last = -1;
      int expected = conn.getContentLength();
      while ((n = in.read(b)) != -1) {
        out.write(b, 0, n);
        total += n;
        if (expected > 0) {
          int pct = (int)(total * 100 / expected);
          if (pct >= last + 5) { last = pct; say("Unduh runtime: " + pct + "%"); }
        }
      }
    } finally { conn.disconnect(); }
    if (!tmp.renameTo(dest)) throw new IOException("Gagal menyimpan runtime");
  }

  void boot() {
    try {
      final String pw = pwFile();
      if (up()) { runOnUiThread(() -> show(pw)); return; }
      File root = new File(getFilesDir(), "desktop");
      File ok = new File(getFilesDir(), "desktop.ok7");
      if (!ok.exists() || !new File(root, "usr/bin/Xvnc").exists()) {
        say("Menyiapkan Linux + Wine + Box64 (diunduh sekali)...");
        root.mkdirs();
        File tar = new File(getCacheDir(), "runtime.tar.gz");
        downloadRuntime(tar);
        Process t = new ProcessBuilder("/system/bin/tar", "-xzf", tar.getPath(), "-C", root.getPath())
            .redirectErrorStream(true).start();
        drain(t);
        int extractCode = t.waitFor();
        tar.delete();
        if (extractCode != 0 || !new File(root, "usr/bin/Xvnc").exists()) { say("Ekstrak runtime gagal."); return; }
        ok.createNewFile();
      }
      File proot = new File(getFilesDir(), "proot");
      copy("proot", proot);
      File lib = new File(getFilesDir(), "lib");
      lib.mkdirs();
      for (String n : getAssets().list("libs")) copy("libs/" + n, new File(lib, n));
      File loader = new File(getFilesDir(), "loader");
      copy("loader", loader);
      copy("start.sh", new File(root, "start.sh"));
      File shm = new File(getCacheDir(), "shm");
      shm.mkdirs();
      new File(root, "dev").mkdirs();
      ProcessBuilder pb = new ProcessBuilder(proot.getPath(), "-0", "-r", root.getPath(),
          "-b", "/dev", "-b", "/proc", "-b", "/sys", "-b", shm.getPath() + ":/dev/shm",
          "-w", "/root", "/bin/sh", "/start.sh");
      pb.environment().remove("LD_PRELOAD");
      pb.environment().put("LD_LIBRARY_PATH", lib.getPath());
      pb.environment().put("PROOT_LOADER", loader.getPath());
      pb.environment().put("PROOT_TMP_DIR", getCacheDir().getPath());
      pb.environment().put("PROOT_NO_SECCOMP", "1");
      pb.environment().put("PW", pw);
      pb.environment().put("PATH", "/usr/sbin:/usr/bin:/sbin:/bin");
      p = pb.redirectErrorStream(true).start();
      new Thread(() -> drain(p)).start();
      for (int i = 0; i < 600 && !dead; i++) {
        if (up()) { runOnUiThread(() -> show(pw)); return; }
        Thread.sleep(1000);
      }
      say("Desktop tidak menyala. Kirim tulisan di layar ini.");
    } catch (Exception e) { say("ERROR: " + e); }
  }

  void show(String pw) {
    if (dead) return;
    WebView w = new WebView(this);
    w.getSettings().setJavaScriptEnabled(true);
    w.getSettings().setDomStorageEnabled(true);
    w.setWebViewClient(new WebViewClient());
    setContentView(w);
    w.loadUrl("http://127.0.0.1:6080/vnc.html?autoconnect=1&resize=scale&password=" + pw);
  }

  @Override protected void onDestroy() {
    dead = true;
    if (p != null) p.destroy();
    super.onDestroy();
  }
}
