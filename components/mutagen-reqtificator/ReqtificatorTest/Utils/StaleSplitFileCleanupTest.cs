using System.IO;
using System.Linq;
using FluentAssertions;
using Mutagen.Bethesda.Plugins;
using Mutagen.Bethesda.Plugins.Order;
using Mutagen.Bethesda.Skyrim;
using Reqtificator;
using Reqtificator.Utils;
using Xunit;

namespace ReqtificatorTest.Utils
{
    /// <summary>
    /// Tests the workaround for https://github.com/Mutagen-Modding/Mutagen/issues/706. Once the workaround is removed,
    /// the first test may be moved to <see cref="BackendTest"/> to verify the upstream fix.
    /// </summary>
    public class StaleSplitFileCleanupTest
    {
        [Fact]
        public void Should_not_leave_split_files_behind_if_the_patch_no_longer_needs_splitting()
        {
            string tempDir = Directory.CreateTempSubdirectory().FullName;
            try
            {
                WritePatchWithMasters(259, tempDir);
                ExportedFiles(tempDir).Should().BeEquivalentTo("export.esp", "export_2.esp");

                WritePatchWithMasters(10, tempDir);
                ExportedFiles(tempDir).Should().BeEquivalentTo("export.esp");
            }
            finally
            {
                Directory.Delete(tempDir, true);
            }
        }

        [Fact]
        public void Should_only_delete_split_files_of_the_given_mod()
        {
            string tempDir = Directory.CreateTempSubdirectory().FullName;
            string[] unrelatedFiles =
                ["export.esp", "export_2.esm", "export_2.txt", "export_Patch.esp", "export2.esp", "other_2.esp"];
            try
            {
                foreach (string file in unrelatedFiles.Concat(["export_2.esp", "export_3.esp", "export_10.esp"]))
                {
                    File.WriteAllText(Path.Combine(tempDir, file), "");
                }

                StaleSplitFileCleanup.DeleteSplitFiles(new ModKey("export", ModType.Plugin), tempDir);

                ExportedFiles(tempDir).Should().BeEquivalentTo(unrelatedFiles);
            }
            finally
            {
                Directory.Delete(tempDir, true);
            }
        }

        private static string[] ExportedFiles(string directory)
        {
            return [.. Directory.GetFiles(directory).Select(f => Path.GetFileName(f))];
        }

        private static void WritePatchWithMasters(int masterCount, string directory)
        {
            var patch = new SkyrimMod(new ModKey("export", ModType.Plugin), SkyrimRelease.SkyrimSE);
            var loadOrder = new LoadOrder<IModListing<ISkyrimModGetter>>();
            for (int i = 1; i <= masterCount; i++)
            {
                var modKey = new ModKey($"dependency{i}", ModType.Plugin);
                patch.Armors.Add(new Armor(new FormKey(modKey, 42), SkyrimRelease.SkyrimSE));
                loadOrder.Add(new ModListing<ISkyrimModGetter>(new SkyrimMod(modKey, SkyrimRelease.SkyrimSE), true));
            }

            Backend.WritePatchToDisk(patch, directory, loadOrder);
        }
    }
}
