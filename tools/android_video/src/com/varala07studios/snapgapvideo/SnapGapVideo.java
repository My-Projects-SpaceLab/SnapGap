package com.varala07studios.snapgapvideo;

import android.app.Activity;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.media.Image;
import android.media.MediaCodec;
import android.media.MediaCodecInfo;
import android.media.MediaCodecList;
import android.media.MediaFormat;
import android.media.MediaMuxer;
import android.net.Uri;
import java.io.File;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.util.ArrayList;
import java.util.concurrent.ArrayBlockingQueue;
import java.util.concurrent.TimeUnit;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/** SnapGap: pictures (NV12) + sound from the game -> an mp4 made by the phone's own encoder -> the phone's share menu.
 *  No permission needed: the file stays in the app's own folder and is lent to the app the player picks. */
public class SnapGapVideo extends GodotPlugin {
    static final int IDLE = 0, WORKING = 1, DONE = 2, FAILED = -1;
    static final long WAIT_US = 10000;
    static final byte[] END = new byte[0];

    /** one video being made; a cancelled one never touches the next one */
    static final class Job {
        final ArrayBlockingQueue<byte[]> frames = new ArrayBlockingQueue<>(4);
        volatile int state = WORKING;
        volatile boolean cancelled = false;
        volatile String error = "";
        File file;
        int w, h, fps, rate;
        byte[] sound;
        Thread thread;
    }

    static final class Packet {
        byte[] data;
        long us;
        int flags;
    }

    private volatile Job job = null;

    public SnapGapVideo(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "SnapGapVideo";
    }

    /** can this phone's encoder make this size? */
    @UsedByGodot
    public boolean can(int w, int h) {
        try {
            for (MediaCodecInfo c : new MediaCodecList(MediaCodecList.REGULAR_CODECS).getCodecInfos()) {
                if (!c.isEncoder()) continue;
                for (String t : c.getSupportedTypes())
                    if (t.equalsIgnoreCase("video/avc") && c.getCapabilitiesForType(t).getVideoCapabilities().isSizeSupported(w, h)) return true;
            }
        } catch (Exception e) {
            return false;
        }
        return false;
    }

    /** sound: 32-bit float stereo */
    @UsedByGodot
    public boolean start(int w, int h, int fps, byte[] sound, int rate) {
        cancel();
        Activity a = getActivity();
        if (a == null) return false;
        Job j = new Job();
        File dir = new File(a.getFilesDir(), "share");
        dir.mkdirs();
        j.file = new File(dir, "SnapGap.mp4");
        j.w = w;
        j.h = h;
        j.fps = fps;
        j.sound = sound;
        j.rate = rate;
        Job before = job;
        job = j;
        j.thread = new Thread(() -> {
            try {
                if (before != null && before.thread != null) before.thread.join(5000);
                encode(j);
                j.state = j.cancelled ? IDLE : DONE;
            } catch (Throwable e) {
                j.error = e.toString();
                j.state = j.cancelled ? IDLE : FAILED;
            }
            j.frames.clear();
        }, "SnapGapVideo");
        j.thread.start();
        return true;
    }

    /** false = the encoder is still busy: try the same picture again a moment later */
    @UsedByGodot
    public boolean addFrame(byte[] nv12) {
        Job j = job;
        return j != null && j.state == WORKING && j.frames.offer(nv12);
    }

    @UsedByGodot
    public void finish() {
        final Job j = job;
        if (j == null) return;
        new Thread(() -> {
            try {
                while (j.state == WORKING && !j.frames.offer(END, 200, TimeUnit.MILLISECONDS)) { }
            } catch (InterruptedException ignored) { }
        }).start();
    }

    @UsedByGodot
    public void cancel() {
        Job j = job;
        if (j == null || j.state != WORKING) return;
        j.cancelled = true;
    }

    @UsedByGodot
    public int state() {
        Job j = job;
        return j == null ? IDLE : j.state;
    }

    @UsedByGodot
    public String error() {
        Job j = job;
        return j == null ? "" : j.error;
    }

    /** the phone's share menu: the video, with the dare and the link as its text (also copied: some apps, like Instagram, drop the text) */
    @UsedByGodot
    public void share(final String text, final String title) {
        final Job j = job;
        final Activity a = getActivity();
        if (j == null || a == null || j.state != DONE) return;
        a.runOnUiThread(() -> {
            try {
                Uri uri = androidx.core.content.FileProvider.getUriForFile(a, a.getPackageName() + ".fileprovider", j.file);
                Intent send = new Intent(Intent.ACTION_SEND);
                send.setType("video/mp4");
                send.putExtra(Intent.EXTRA_STREAM, uri);
                send.putExtra(Intent.EXTRA_TEXT, text);
                send.setClipData(ClipData.newRawUri("SnapGap", uri));
                send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                ClipboardManager cb = (ClipboardManager) a.getSystemService(Context.CLIPBOARD_SERVICE);
                if (cb != null) cb.setPrimaryClip(ClipData.newPlainText("SnapGap", text));
                a.startActivity(Intent.createChooser(send, title));
            } catch (Exception e) {
                j.error = e.toString();
                android.util.Log.e("SnapGapVideo", "share", e);
            }
        });
    }

    // ---------------- the work, on its own thread ----------------
    static void encode(Job j) throws Exception {
        ArrayList<Packet> aac = new ArrayList<>();
        MediaFormat soundFormat = encodeSound(j, aac);
        MediaCodec c = openVideo(j);
        MediaMuxer mux = null;
        boolean started = false;
        try {
            mux = new MediaMuxer(j.file.getAbsolutePath(), MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4);
            MediaCodec.BufferInfo info = new MediaCodec.BufferInfo();
            int videoTrack = -1, soundTrack = -1, sent = 0, nextSound = 0;
            boolean allIn = false, allOut = false;
            byte[] waiting = null;
            long quiet = System.nanoTime();
            while (!allOut) {
                if (j.cancelled) return;
                if (!allIn) {
                    if (waiting == null) waiting = j.frames.poll(5, TimeUnit.MILLISECONDS);
                    if (waiting != null) {
                        int i = c.dequeueInputBuffer(WAIT_US);
                        if (i >= 0) {
                            long us = sent * 1000000L / j.fps;
                            if (waiting == END) {
                                c.queueInputBuffer(i, 0, 0, us, MediaCodec.BUFFER_FLAG_END_OF_STREAM);
                                allIn = true;
                            } else {
                                c.queueInputBuffer(i, 0, fill(c, i, waiting, j.w, j.h), us, 0);
                                sent++;
                            }
                            waiting = null;
                            quiet = System.nanoTime();
                        }
                    }
                }
                int o = c.dequeueOutputBuffer(info, allIn ? WAIT_US : 0);
                if (o == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    videoTrack = mux.addTrack(c.getOutputFormat());
                    if (soundFormat != null) soundTrack = mux.addTrack(soundFormat);
                    mux.start();
                    started = true;
                } else if (o >= 0) {
                    quiet = System.nanoTime();
                    ByteBuffer b = c.getOutputBuffer(o);
                    if (started && b != null && info.size > 0 && (info.flags & MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0) {
                        while (soundTrack >= 0 && nextSound < aac.size() && aac.get(nextSound).us <= info.presentationTimeUs)
                            write(mux, soundTrack, aac.get(nextSound++));
                        b.position(info.offset);
                        b.limit(info.offset + info.size);
                        mux.writeSampleData(videoTrack, b, info);
                    }
                    allOut = (info.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0;
                    c.releaseOutputBuffer(o, false);
                }
                if (System.nanoTime() - quiet > 60000000000L) throw new Exception("the encoder did not answer");
            }
            if (!started || sent == 0) throw new Exception("no pictures");
            while (soundTrack >= 0 && nextSound < aac.size()) write(mux, soundTrack, aac.get(nextSound++));
            mux.stop();                      // finishes the file; an error here means the file is not good
        } finally {
            try { c.stop(); } catch (Exception ignored) { }
            c.release();
            if (mux != null) try { mux.release(); } catch (Exception ignored) { }
            if (j.cancelled) j.file.delete();
        }
    }

    static void write(MediaMuxer mux, int track, Packet p) {
        MediaCodec.BufferInfo q = new MediaCodec.BufferInfo();
        q.set(0, p.data.length, p.us, p.flags);
        mux.writeSampleData(track, ByteBuffer.wrap(p.data), q);
    }

    static MediaCodec openVideo(Job j) throws Exception {
        Exception last = null;
        for (int go = 0; go < 2; go++) {     // some phones refuse the colour notes: then without them
            MediaCodec c = MediaCodec.createEncoderByType("video/avc");
            try {
                MediaFormat f = MediaFormat.createVideoFormat("video/avc", j.w, j.h);
                f.setInteger(MediaFormat.KEY_COLOR_FORMAT, MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible);
                f.setInteger(MediaFormat.KEY_BIT_RATE, j.w * j.h * 5);
                f.setInteger(MediaFormat.KEY_FRAME_RATE, j.fps);
                f.setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1);
                if (go == 0) {
                    f.setInteger(MediaFormat.KEY_COLOR_STANDARD, MediaFormat.COLOR_STANDARD_BT709);
                    f.setInteger(MediaFormat.KEY_COLOR_RANGE, MediaFormat.COLOR_RANGE_LIMITED);
                    f.setInteger(MediaFormat.KEY_COLOR_TRANSFER, MediaFormat.COLOR_TRANSFER_SDR_VIDEO);
                }
                c.configure(f, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE);
                c.start();
                return c;
            } catch (Exception e) {
                last = e;
                c.release();
            }
        }
        throw last;
    }

    /** puts one NV12 picture into the encoder's own layout (phones differ: row lengths, U and V order) */
    static int fill(MediaCodec c, int index, byte[] nv12, int w, int h) {
        int room = c.getInputBuffer(index).capacity();
        int plain = w * h * 3 / 2;
        Image im = c.getInputImage(index);
        if (im == null) {
            ByteBuffer b = c.getInputBuffer(index);
            b.clear();
            b.put(nv12, 0, plain);
            return plain;
        }
        return copy(im.getPlanes(), nv12, w, h) ? plain : room;
    }

    /** true = the layout has no gaps */
    static boolean copy(Image.Plane[] p, byte[] nv12, int w, int h) {
        ByteBuffer y = p[0].getBuffer();
        int rs = p[0].getRowStride();
        for (int r = 0; r < h; r++) {
            y.position(r * rs);
            y.put(nv12, r * w, w);
        }
        byte[] line = new byte[w];
        for (int k = 1; k <= 2; k++) {
            ByteBuffer b = p[k].getBuffer();
            int crs = p[k].getRowStride(), ps = p[k].getPixelStride();
            for (int r = 0; r < h / 2; r++) {
                int from = w * h + r * w + (k - 1);
                int at = r * crs;
                if (ps == 1) {
                    for (int x = 0; x < w / 2; x++) line[x] = nv12[from + 2 * x];
                    b.position(at);
                    b.put(line, 0, w / 2);
                } else {
                    for (int x = 0; x < w / 2; x++) b.put(at + x * ps, nv12[from + 2 * x]);
                }
            }
        }
        return rs == w;
    }

    static MediaFormat encodeSound(Job j, ArrayList<Packet> out) throws Exception {
        if (j.sound == null || j.sound.length < 8) return null;
        java.nio.FloatBuffer in = ByteBuffer.wrap(j.sound).order(ByteOrder.LITTLE_ENDIAN).asFloatBuffer();
        MediaFormat f = MediaFormat.createAudioFormat("audio/mp4a-latm", j.rate, 2);
        f.setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC);
        f.setInteger(MediaFormat.KEY_BIT_RATE, 128000);
        f.setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 16384);
        MediaCodec c = MediaCodec.createEncoderByType("audio/mp4a-latm");
        MediaFormat made = null;
        try {
            c.configure(f, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE);
            c.start();
            MediaCodec.BufferInfo info = new MediaCodec.BufferInfo();
            long frames = 0;
            boolean allIn = false, allOut = false;
            long quiet = System.nanoTime();
            while (!allOut) {
                if (j.cancelled) return null;
                if (!allIn) {
                    int i = c.dequeueInputBuffer(WAIT_US);
                    if (i >= 0) {
                        ByteBuffer b = c.getInputBuffer(i);
                        b.clear();
                        b.order(ByteOrder.nativeOrder());
                        int n = Math.min(b.remaining() / 4, in.remaining() / 2);
                        long us = frames * 1000000L / j.rate;
                        for (int k = 0; k < n * 2; k++) b.putShort((short) (Math.max(-1f, Math.min(1f, in.get())) * 32767f));
                        frames += n;
                        allIn = in.remaining() < 2;
                        c.queueInputBuffer(i, 0, n * 4, us, allIn ? MediaCodec.BUFFER_FLAG_END_OF_STREAM : 0);
                        quiet = System.nanoTime();
                    }
                }
                int o = c.dequeueOutputBuffer(info, allIn ? WAIT_US : 0);
                if (o == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    made = c.getOutputFormat();
                } else if (o >= 0) {
                    quiet = System.nanoTime();
                    ByteBuffer b = c.getOutputBuffer(o);
                    if (b != null && info.size > 0 && (info.flags & MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0) {
                        Packet p = new Packet();
                        p.data = new byte[info.size];
                        b.position(info.offset);
                        b.get(p.data);
                        p.us = Math.max(0, info.presentationTimeUs);
                        p.flags = info.flags & MediaCodec.BUFFER_FLAG_KEY_FRAME;
                        out.add(p);
                    }
                    allOut = (info.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0;
                    c.releaseOutputBuffer(o, false);
                }
                if (System.nanoTime() - quiet > 20000000000L) throw new Exception("the sound encoder did not answer");
            }
        } finally {
            try { c.stop(); } catch (Exception ignored) { }
            c.release();
        }
        return made;
    }
}
