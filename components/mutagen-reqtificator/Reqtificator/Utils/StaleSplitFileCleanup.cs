using System.IO;
using System.Linq;
using Mutagen.Bethesda.Plugins;
using Mutagen.Bethesda.Plugins.Analysis;
using Serilog;

namespace Reqtificator.Utils
{
    /// <summary>
    /// Workaround for https://github.com/Mutagen-Modding/Mutagen/issues/706: Mutagen's auto split only removes old
    /// split files if the current write is split, too. Once the fix is available, delete this class, its tests and the
    /// call in <see cref="Backend.WritePatchToDisk"/>.
    /// </summary>
    internal static class StaleSplitFileCleanup
    {
        /// <summary>
        /// Deletes all split files (Mod_2.esp, Mod_3.esp, ...) of the given mod, but not the mod itself. Must be called
        /// before writing the mod because afterwards stale split files can't be distinguished from new ones.
        /// </summary>
        public static void DeleteSplitFiles(ModKey modKey, string directory)
        {
            var splitFiles = Directory.GetFiles(directory)
                .Where(f => ModKey.TryFromFileName(Path.GetFileName(f), out var candidate)
                    && MultiModFileAnalysis.IsSplitModSibling(candidate, modKey));

            foreach (string splitFile in splitFiles)
            {
                Log.Information($"deleting split file from previous run: {splitFile}");
                File.Delete(splitFile);
            }
        }
    }
}
