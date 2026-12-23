using System;
using System.IO;
using System.Linq;
using FluentAssertions;
using Mutagen.Bethesda.Plugins;
using Mutagen.Bethesda.Plugins.Order;
using Mutagen.Bethesda.Skyrim;
using Reqtificator;
using Reqtificator.StaticReferences;
using Xunit;

namespace ReqtificatorTest
{
    public class BackendTest
    {
        [Fact]
        public void Should_export_a_patch_if_everything_works_as_planned()
        {
            var dummyMod = new SkyrimMod(new ModKey("export", ModType.Plugin), SkyrimRelease.SkyrimSE);
            for (int i = 1; i < 10; i++)
            {
                _ = new Armor(dummyMod, $"item{i}");
            }
            string tempDir = Path.GetTempPath();
            var loadOrder = new LoadOrder<IModListing<ISkyrimModGetter>>();

            Backend.WritePatchToDisk(dummyMod, tempDir, loadOrder);
            File.Exists(Path.Combine(tempDir, dummyMod.ModKey.FileName)).Should().BeTrue();
        }

        [Fact]
        public void Should_split_the_patch_if_there_are_too_many_masters()
        {
            var dummyMod = new SkyrimMod(new ModKey("export", ModType.Plugin), SkyrimRelease.SkyrimSE);
            var loadOrder = new LoadOrder<IModListing<ISkyrimModGetter>>();
            for (int i = 1; i < 260; i++)
            {
                var modKey = new ModKey($"dependency{i}", ModType.Plugin);
                var record = new Armor(new FormKey(modKey, 42), SkyrimRelease.SkyrimSE);
                var mod = new ModListing<ISkyrimModGetter>(new SkyrimMod(modKey, SkyrimRelease.SkyrimSE), true);
                dummyMod.Armors.Add(record);
                loadOrder.Add(mod);
            }
            string tempDir = Directory.CreateTempSubdirectory().FullName;

            try
            {
                Backend.WritePatchToDisk(dummyMod, tempDir, loadOrder);

                var exportedFiles = Directory.GetFiles(tempDir).Select(Path.GetFileName);
                exportedFiles.Should().BeEquivalentTo("export.esp", "export_2.esp");

                var exportedMods = Directory.GetFiles(tempDir)
                    .Select(f => SkyrimMod.CreateFromBinary(f, SkyrimRelease.SkyrimSE))
                    .ToList();
                exportedMods.Should().AllSatisfy(m => m.ModHeader.MasterReferences.Count.Should().BeLessThanOrEqualTo(254));
                exportedMods.Sum(m => m.Armors.Count).Should().Be(259);
            }
            finally
            {
                Directory.Delete(tempDir, true);
            }
        }

        [Fact]
        public void Should_store_the_full_number_of_plugins_even_if_the_export_of_a_split_patch_fails()
        {
            var countKey = GlobalVariables.PatchPluginCount.FormKey;
            var patch = new SkyrimMod(new ModKey("export", ModType.Plugin), SkyrimRelease.SkyrimSE);
            patch.Globals.Add(new GlobalInt(countKey, SkyrimRelease.SkyrimSE) { Data = 0 });
            var loadOrder = new LoadOrder<IModListing<ISkyrimModGetter>>
            {
                new ModListing<ISkyrimModGetter>(new SkyrimMod(countKey.ModKey, SkyrimRelease.SkyrimSE), true)
            };
            // the more records depend on Requiem alone, the earlier they are exported, together with the global
            for (uint i = 1; i < 20; i++)
            {
                patch.Armors.Add(new Armor(new FormKey(countKey.ModKey, i), SkyrimRelease.SkyrimSE));
            }
            for (int i = 1; i <= 259; i++)
            {
                var modKey = new ModKey($"dependency{i}", ModType.Plugin);
                patch.Armors.Add(new Armor(new FormKey(modKey, 42), SkyrimRelease.SkyrimSE));
                loadOrder.Add(new ModListing<ISkyrimModGetter>(new SkyrimMod(modKey, SkyrimRelease.SkyrimSE), true));
            }
            string tempDir = Directory.CreateTempSubdirectory().FullName;

            try
            {
                // a directory with the name of the second plugin makes the export fail after the first plugin
                Directory.CreateDirectory(Path.Combine(tempDir, "export_2.esp"));

                var export = () => Backend.WritePatchToDisk(patch, tempDir, loadOrder);

                export.Should().Throw<Exception>();
                var exportedMod = SkyrimMod.CreateFromBinary(Path.Combine(tempDir, "export.esp"), SkyrimRelease.SkyrimSE);
                exportedMod.Globals.Should().ContainSingle().Which.RawFloat.Should().Be(2);
            }
            finally
            {
                Directory.Delete(tempDir, true);
            }
        }

        [Theory]
        [InlineData(10, 1)]
        [InlineData(253, 1)]
        [InlineData(254, 2)]
        [InlineData(259, 2)]
        [InlineData(600, 3)]
        public void Should_store_the_number_of_plugins_in_the_patch(int masterCount, int expectedPlugins)
        {
            var countKey = GlobalVariables.PatchPluginCount.FormKey;
            var patch = new SkyrimMod(new ModKey("export", ModType.Plugin), SkyrimRelease.SkyrimSE);
            patch.Globals.Add(new GlobalInt(countKey, SkyrimRelease.SkyrimSE) { Data = 0 });
            var loadOrder = new LoadOrder<IModListing<ISkyrimModGetter>>
            {
                new ModListing<ISkyrimModGetter>(new SkyrimMod(countKey.ModKey, SkyrimRelease.SkyrimSE), true)
            };
            for (int i = 1; i <= masterCount; i++)
            {
                var modKey = new ModKey($"dependency{i}", ModType.Plugin);
                patch.Armors.Add(new Armor(new FormKey(modKey, 42), SkyrimRelease.SkyrimSE));
                loadOrder.Add(new ModListing<ISkyrimModGetter>(new SkyrimMod(modKey, SkyrimRelease.SkyrimSE), true));
            }
            string tempDir = Directory.CreateTempSubdirectory().FullName;

            try
            {
                var plugins = Backend.WritePatchToDisk(patch, tempDir, loadOrder);

                plugins.Should().HaveCount(expectedPlugins);
                Directory.GetFiles(tempDir).Select(Path.GetFileName).Should().BeEquivalentTo(plugins);
                var exportedMods = plugins
                    .Select(f => SkyrimMod.CreateFromBinary(Path.Combine(tempDir, f), SkyrimRelease.SkyrimSE))
                    .ToList();
                exportedMods.Sum(m => m.Armors.Count).Should().Be(masterCount);
                exportedMods.SelectMany(m => m.Globals).Should().ContainSingle().Which.RawFloat.Should().Be(expectedPlugins);
            }
            finally
            {
                Directory.Delete(tempDir, true);
            }
        }
    }
}